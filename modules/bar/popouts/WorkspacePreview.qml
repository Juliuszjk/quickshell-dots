pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import ".."
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../../../utils"

// WorkspacePreview — bar dropdown under the workspace strip: the hovered
// workspace's windows in miniature, laid out as on screen and cropped to their
// bounding box, with app badges. Click a window to focus it, anywhere else to switch there.
// Windows are captured once per show (ScreencopyView, not live): Hyprland can
// capture a window on a hidden workspace, but the app doesn't redraw while
// hidden, so live capture would only re-copy the same frame every refresh
// (≈15 % Hyprland + 11 % shell CPU per window, measured).

BarDropdownMenu {
    id: root
    centred: false

    property int wsId: 0   // workspace to show; 0 while closing keeps the last one

    signal activated()     // a click focused a window or switched workspace

    // ── SHOWN WORKSPACE ───────────────────────────────────────────────────────
    // A fresh open shows the workspace at once; switching while open fades the
    // windows out and the new ones in over the same wallpaper
    property int shownWs: 0

    onWsIdChanged: {
        if (wsId <= 0 || wsId === shownWs) return
        if (shownH < 0.5) { swapAnim.stop(); swapLayerOpacity = 1; shownWs = wsId }
        else swapAnim.restart()
    }

    // Window positions come from the last IPC snapshot, so take a fresh one on
    // every show (callLater: an open sets both at once)
    onShownWsChanged:     if (shownWs > 0) Qt.callLater(refreshSnapshot)
    onTriggerItemChanged: if (triggerItem) Qt.callLater(refreshSnapshot)

    function refreshSnapshot() {
        Hyprland.refreshToplevels()
        // A call still running would swallow this one; rerun once it exits
        if (stackProc.running) stackProc.rerun = true
        else stackProc.running = true
    }

    // ── STACKING ──────────────────────────────────────────────────────────────
    // Hyprland draws tiled windows first, then floating ones in its window-list
    // order (a raised window moves to the end). `hyprctl clients` lists windows
    // in that order, while Quickshell's toplevel model keeps creation order and
    // focus history isn't the stacking (focus follows the mouse without raising)
    property var stackOrder: ({})

    Process {
        id: stackProc
        property bool rerun: false
        command: ["hyprctl", "clients", "-j"]
        onExited: if (rerun) { rerun = false; running = true }
        stdout: StdioCollector {
            onStreamFinished: {
                const order = {}
                try {
                    // HyprlandToplevel.address is hex without "0x" or leading zeros
                    JSON.parse(text).forEach((c, i) => order[String(c.address).replace(/^0x0*/, "")] = i)
                } catch (e) {}
                root.stackOrder = order
            }
        }
    }

    property real swapLayerOpacity: 1
    SequentialAnimation {
        id: swapAnim
        NumberAnimation { target: root; property: "swapLayerOpacity"; to: 0; duration: 100; easing.type: Easing.OutQuad }
        // Closed meanwhile (wsId 0): keep the last workspace while it folds
        ScriptAction    { script: if (root.wsId > 0) root.shownWs = root.wsId }
        NumberAnimation { target: root; property: "swapLayerOpacity"; to: 1; duration: 150; easing.type: Easing.OutQuad }
    }

    readonly property var windows: Svc.Hypr.wsMap[shownWs] ?? []

    // A fullscreen or maximized window covers the tiled ones. Floating windows
    // stay above a maximized one, and above a fullscreen one when they come
    // after it in Hyprland's stacking (opened or raised over it)
    readonly property var fullscreenWin: windows.find(t => (t.lastIpcObject?.fullscreen ?? 0) > 0) ?? null
    readonly property bool maximizedOnly: (fullscreenWin?.lastIpcObject?.fullscreen ?? 0) === 1
    function isShown(t) {
        const ipc = t.lastIpcObject ?? {}
        if ((ipc.size?.[0] ?? 0) <= 0 || ipc.hidden) return false
        if (!fullscreenWin || t === fullscreenWin) return true
        if (!ipc.floating) return false
        return maximizedOnly
            || (stackOrder[t.address] ?? -1) > (stackOrder[fullscreenWin.address] ?? Infinity)
    }
    readonly property int shownCount: windows.filter(t => isShown(t)).length

    // ── SCALE ─────────────────────────────────────────────────────────────────
    // A fixed scale (the full screen would be 512 px wide, ≈1/5 of 2560 px), so
    // windows keep the same size on every workspace; the miniature is cropped to
    // the windows' bounding box (clamped to the monitor), with no desktop behind
    readonly property real maxW:      512
    readonly property var  monitor:   Hyprland.workspaces.values.find(w => w.id === root.shownWs)?.monitor
                                      ?? Hyprland.focusedMonitor
    readonly property real monX:      monitor?.x ?? 0
    readonly property real monY:      monitor?.y ?? 0
    readonly property real monW:      monitor ? monitor.width  / monitor.scale : 2560
    readonly property real monH:      monitor ? monitor.height / monitor.scale : 1600
    readonly property real miniScale: maxW / monW

    // Bounding box of the shown windows, in monitor-local logical pixels
    readonly property rect box: {
        let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity
        for (const t of root.windows) {
            const ipc = t.lastIpcObject ?? {}
            const at = ipc.at, size = ipc.size
            if (!at || !size || !root.isShown(t)) continue
            x0 = Math.min(x0, at[0] - monX);           y0 = Math.min(y0, at[1] - monY)
            x1 = Math.max(x1, at[0] - monX + size[0]); y1 = Math.max(y1, at[1] - monY + size[1])
        }
        if (x0 === Infinity) return Qt.rect(0, 0, 0, 0)
        x0 = Math.max(0, x0); y0 = Math.max(0, y0)
        x1 = Math.min(monW, x1); y1 = Math.min(monH, y1)
        return Qt.rect(x0, y0, Math.max(0, x1 - x0), Math.max(0, y1 - y0))
    }
    readonly property bool hasBox: box.width > 0 && box.height > 0
    readonly property real miniW:  Math.round(box.width  * miniScale)
    readonly property real miniH:  Math.round(box.height * miniScale)

    // ── HEADER ────────────────────────────────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin:  2
        Layout.leftMargin: 2
        Layout.rightMargin: 2
        spacing: 10
        opacity: root.swapLayerOpacity

        Text {
            text: qsTr("Workspace %1").arg(root.shownWs)
            color: Theme.fgMain
            font.family: Theme.textFont
            font.pixelSize: 15
            font.bold: true
            Layout.alignment: Qt.AlignBaseline
        }

        Text {
            text: root.shownCount === 1 ? qsTr("1 window")
                : qsTr("%1 windows").arg(root.shownCount)
            color: Theme.fgMuted
            font.family: Theme.textFont
            font.pixelSize: 12
            Layout.alignment: Qt.AlignBaseline
        }
    }

    // ── MINIATURE ─────────────────────────────────────────────────────────────
    // Loaded only while the dropdown is shown, so the captures are released
    // when it closes and taken again on the next open. The box is the windows'
    // exact extent, so its square clip only trims parts off the monitor; each
    // window clips itself, so its outline keeps its own rounded corners
    Loader {
        Layout.preferredWidth:  root.hasBox ? root.miniW : root.minMenuW - 16
        Layout.preferredHeight: root.hasBox ? root.miniH : 64
        Layout.alignment:       Qt.AlignHCenter
        Layout.bottomMargin:    4
        active: root.isVisible

        sourceComponent: Item {
            clip: true

            MouseArea {
                anchors.fill: parent
                cursorShape:  Qt.PointingHandCursor
                onClicked: {
                    Hyprland.dispatch(`hl.dsp.focus({ workspace = ${root.shownWs} })`)
                    root.activated()
                }
            }

            Item {
                anchors.fill: parent
                opacity: root.swapLayerOpacity

                // ScriptModel keeps delegates (and their captures) when wsMap
                // is replaced by a change elsewhere
                Repeater {
                    model: ScriptModel { values: root.windows }
                    delegate: miniWindow
                }
            }
        }
    }

    // ── WINDOW ────────────────────────────────────────────────────────────────
    Component {
        id: miniWindow

        Item {
            id: win
            required property var modelData

            readonly property var ipc:  modelData.lastIpcObject ?? {}
            readonly property var at:   ipc.at   ?? [0, 0]
            readonly property var size: ipc.size ?? [0, 0]
            readonly property string cls:  Svc.Hypr.classOf(modelData)
            readonly property string glyph: Svc.Hypr.getIcon(cls, modelData.title ?? "")

            x:      (at[0] - root.monX - root.box.x) * root.miniScale
            y:      (at[1] - root.monY - root.box.y) * root.miniScale
            width:  size[0] * root.miniScale
            height: size[1] * root.miniScale
            // Stacked as on screen: floating above tiled, then Hyprland's order
            // (focus history until the stacking snapshot arrives)
            z:       (ipc.floating ? 10000 : 0)
                     + (root.stackOrder[win.modelData.address] ?? -(ipc.focusHistoryID ?? 0))
            visible: root.isShown(win.modelData)

            ClippingRectangle {
                anchors.fill: parent
                radius: Theme.radiusInner * root.miniScale
                color:  Theme.bgCard

                // Shown until the capture arrives (or if it fails)
                Text {
                    anchors.centerIn: parent
                    visible:        !capture.hasContent
                    text:           win.glyph
                    font.family:    Icons.fontFor(text)
                    font.pixelSize: 20
                    color:          Theme.fgMuted
                }

                ScreencopyView {
                    id: capture
                    anchors.fill:  parent
                    captureSource: win.modelData.wayland
                    live:          false
                }
            }

            // Outline; the accent marks the window a click would focus
            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusInner * root.miniScale
                color:  "transparent"
                border.width: winHover.hovered ? 2 : 1
                border.color: winHover.hovered ? Theme.accent : Theme.border
            }

            // App badge, when the window is big enough to hold one
            Rectangle {
                x: 6
                y: parent.height - height - 6
                visible: parent.width >= 60 && parent.height >= 36
                width:   Math.min(badgeRow.implicitWidth + 16, parent.width - 12)
                height:  24
                radius:  height / 2
                color:   Colors.bg
                clip:    true

                Row {
                    id: badgeRow
                    x: 7
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text:           win.glyph
                        font.family:    Icons.fontFor(text)
                        font.pixelSize: 14
                        color:          Theme.accent
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width:  Math.min(implicitWidth, win.width - 12 - 16 - 6 - 14)
                        text:   DesktopEntries.heuristicLookup(win.cls)?.name || win.cls
                        elide:  Text.ElideRight
                        color:  Theme.fgMain
                        font.family:    Theme.textFont
                        font.pixelSize: 12
                        font.weight:    Font.DemiBold
                    }
                }
            }

            HoverHandler { id: winHover; cursorShape: Qt.PointingHandCursor }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    Hyprland.dispatch(`hl.dsp.focus({ window = 'address:0x${win.modelData.address}' })`)
                    root.activated()
                }
            }
        }
    }
}
