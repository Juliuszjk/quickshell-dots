import QtQuick
import Quickshell.Hyprland
import ".."
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../../../utils"

// Workspaces — the bar's ten workspace slots with one glyph per window, the
// sliding active pill and hover/press pills; windows come from Svc.Hypr.wsMap.
// Hovering an inactive workspace opens its miniature (WorkspacePreview).
Item {
    id: wsRoot

    property var  overlay: null   // Bar's menu layer, where the preview is drawn

    implicitWidth:  wsContainer.width
    implicitHeight: wsContainer.height

    // ── HOVER PREVIEW ─────────────────────────────────────────────────────────
    // Opens after a short hover, so sliding across the strip doesn't flash it;
    // once open it follows the hovered workspace at once. The active workspace
    // and empty ones have no preview.
    property int previewWs: 0

    // The hovered workspace if it can be previewed. A binding, so it follows the
    // hover, the active workspace (a switch by keybind under a resting pointer)
    // and the window map whatever order their updates arrive in
    readonly property int hoverTarget: canPreview(wsContainer.hoveredId) ? wsContainer.hoveredId : 0
    onHoverTargetChanged: previewHover(hoverTarget)

    Timer {
        id: previewOpenTimer
        interval: 200
        onTriggered: if (wsRoot.hoverTarget > 0) wsRoot.previewWs = wsRoot.hoverTarget
    }

    // Another open dropdown (e.g. Wi-Fi waiting for a password) keeps the bar's
    // input mask, so the preview stays shut while one is open
    function canPreview(id) {
        const other = overlay ? overlay.activeMenu : null
        return id > 0 && id !== Svc.Hypr.activeWsId && (Svc.Hypr.wsMap[id] ?? []).length > 0
            && !(other && other !== preview && other.open)
    }

    function previewHover(target) {
        if (target > 0) {
            preview.cancelClose()
            if (previewWs > 0) previewWs = target
            else previewOpenTimer.restart()
        } else {
            previewOpenTimer.stop()
            if (previewWs > 0) preview.scheduleClose()
        }
    }

    function closePreview() { previewOpenTimer.stop(); previewWs = 0 }

    Connections {
        target: Svc.Hypr
        function onActiveWsIdChanged() {
            if (wsRoot.previewWs === Svc.Hypr.activeWsId) wsRoot.closePreview()
        }
        // The shown workspace lost its last window
        function onWsMapChanged() {
            if (wsRoot.previewWs > 0 && (Svc.Hypr.wsMap[wsRoot.previewWs] ?? []).length === 0) wsRoot.closePreview()
        }
    }

    WorkspacePreview {
        id: preview
        overlay:     wsRoot.overlay
        anchorItem:  wsContainer
        triggerItem: wsRoot.previewWs > 0 ? wsContainer : null
        wsId:        wsRoot.previewWs
        // The drop leaves from the shown workspace's slot, and drains back into it
        dropX: {
            const it = shownWs > 0 ? wsRepeater.itemAt(shownWs - 1) : null
            return it ? pill.x + wsRow.x + it.x + it.width / 2 : NaN
        }
        // Moving from the body onto a workspace, the slot's hover-enter can
        // arrive before the body's leave, so keep it open over a target
        onRequestClose: if (wsRoot.hoverTarget === 0) wsRoot.closePreview()
        onActivated:    wsRoot.closePreview()
    }

    Rectangle {
        id: wsContainer
        height: 34
        width:  wsRow.width + 22
        anchors.left:           parent.left
        anchors.verticalCenter: parent.verticalCenter
        radius: 17
        // While the preview is shown it draws this background as part of its shape
        color:  preview.isVisible ? "transparent" : Svc.BarStyle.pillBg
        clip:   true

        property int hoveredId:   0
        property int pressedId:   0
        property var hoveredItem: hoveredId > 0 ? wsRepeater.itemAt(hoveredId - 1) : null
        property var pressedItem: pressedId > 0 ? wsRepeater.itemAt(pressedId - 1) : null

        Rectangle {
            id: activePill
            property bool ready: false
            property var targetItem: {
                const _dep = wsRepeater.count
                return wsRepeater.itemAt(Svc.Hypr.activeWsId - 1)
            }
            x:      targetItem ? wsRow.x + targetItem.x : 0
            width:  targetItem ? targetItem.width : 0
            height: 22
            anchors.verticalCenter: parent.verticalCenter
            radius: 13
            color:  Theme.accent

            onTargetItemChanged: {
                if (!ready && targetItem) ready = true
            }

            Behavior on x     { enabled: activePill.ready; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            Behavior on width { enabled: activePill.ready; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        }

        Item {
            id: hoverPillLayer
            anchors.fill: parent
            visible: wsContainer.hoveredId > 0 && wsContainer.hoveredId !== Svc.Hypr.activeWsId
            opacity: visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Rectangle {
                property var t: wsContainer.hoveredItem
                x:      t ? wsRow.x + t.x : 0
                width:  t ? t.width : 0
                height: 25
                anchors.verticalCenter: parent.verticalCenter
                radius: 13
                gradient: Gradient {
                    GradientStop { position: 0.0;  color: Colors.hoverPill }
                    GradientStop { position: 0.45; color: Colors.hoverPillStrong }
                    GradientStop { position: 1.0;  color: Colors.hoverPill }
                }
                Behavior on x     { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.10 } }
                Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.08 } }
            }
        }

        Item {
            id: pressPillLayer
            anchors.fill: parent
            visible: wsContainer.pressedId > 0
            opacity: visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
            Rectangle {
                property var t: wsContainer.pressedItem
                x:      t ? wsRow.x + t.x : 0
                width:  t ? t.width : 0
                height: 25
                anchors.verticalCenter: parent.verticalCenter
                radius: 13
                color:  Theme.fgMain
                opacity: 0.10
                Behavior on x     { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            }
        }

        Row {
            id: wsRow
            anchors.centerIn: parent
            spacing: 2

            Repeater {
                id: wsRepeater
                model: 10

                Item {
                    id: wsDelegate
                    property int  wsId:       index + 1
                    property bool isActive:   Svc.Hypr.activeWsId === wsId
                    property var  wsWindows:  Svc.Hypr.wsMap[wsId] ?? []
                    property int  winCount:   wsWindows.length
                    property bool hasWindows: winCount > 0

                    width:  hasWindows ? (winCount * 22 + 12) : 26
                    height: 34

                    HoverHandler {
                        id: wsHover
                        onHoveredChanged: {
                            if (hovered) wsContainer.hoveredId = wsId
                            else if (wsContainer.hoveredId === wsId) wsContainer.hoveredId = 0
                        }
                    }

                    y:     wsPress.pressed ? 1 : ((!isActive && wsHover.hovered) ? -2 : 0)
                    scale: (wsPress.pressed ? 0.96 : 1.0) * ((!isActive && wsHover.hovered) ? 1.10 : 1.0)
                    Behavior on y     { NumberAnimation { duration: 180;    easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.08 } }

                    Text {
                        anchors.centerIn: parent
                        visible:        !wsDelegate.hasWindows
                        text:           "•"
                        font.family:    Theme.iconFont
                        font.pixelSize: 16
                        lineHeight:     0.8
                        verticalAlignment: Text.AlignVCenter
                        color: isActive ? Theme.bgItem : (wsHover.hovered ? Theme.fgMain : Theme.fgMuted)
                        Behavior on color { ColorAnimation { duration: 140 } }
                    }

                    Row {
                        anchors.centerIn: parent
                        spacing: 0
                        visible: wsDelegate.hasWindows

                        Repeater {
                            model: wsDelegate.wsWindows
                            Item {
                                width:  22
                                height: 22

                                // The title is live; the class comes from the IPC snapshot or the Wayland app id
                                property string safeClass: Svc.Hypr.classOf(modelData)
                                                           || String(modelData?.lastIpcObject?.initialClass ?? modelData?.title ?? "")
                                property string safeTitle: String(modelData?.title ?? "")

                                QtObject {
                                    id: flashColor
                                    property color val: Theme.fgMain
                                    SequentialAnimation on val {
                                        running: modelData.urgent; loops: Animation.Infinite
                                        ColorAnimation { to: Theme.accentRed; duration: 200 }
                                        ColorAnimation { to: Theme.fgMain;    duration: 200 }
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text:           Svc.Hypr.getIcon(parent.safeClass, parent.safeTitle)
                                    font.family:    Icons.fontFor(text)
                                    font.pixelSize: 20
                                    lineHeight:     0.8
                                    verticalAlignment: Text.AlignVCenter
                                    font.hintingPreference: Font.PreferNoHinting
                                    color: wsDelegate.isActive ? Theme.bgItem
                                          : (modelData.urgent  ? flashColor.val
                                          : (wsHover.hovered   ? Theme.fgMain : Theme.fgMuted))
                                    scale: (wsDelegate.isActive && wsHover.hovered) ? 1.25 : 1.0
                                    Behavior on color { enabled: !modelData.urgent; ColorAnimation { duration: 140 } }
                                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: wsPress
                        anchors.fill: parent; hoverEnabled: true
                        onPressed:  wsContainer.pressedId = wsId
                        onReleased: if (wsContainer.pressedId === wsId) wsContainer.pressedId = 0
                        onCanceled: if (wsContainer.pressedId === wsId) wsContainer.pressedId = 0
                        onClicked: {
                            wsRoot.closePreview()
                            Hyprland.dispatch(`hl.dsp.focus({ workspace = ${wsId} })`)
                        }
                    }
                }
            }

            // The voice-commands daemon, as an eleventh slot
            VoiceSlot {}
        }
    }
}
