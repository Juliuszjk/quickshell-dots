import QtQuick
import QtQuick.Shapes
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../theme.js" as Theme
import "../../services" as Svc
import "../../utils"

// PickerWindow — the area picker over the frozen frame of one monitor: the
// screen dims, a crosshair follows the pointer, windows light up under it. Drag
// for a rectangle or click a window to take it whole (Window mode only takes
// windows, Screen takes the monitor); then Copy / Save / Edit / Text from the
// toolbar or Ctrl+C / S / E / T, or Enter to copy. The toolbar's first switch (or Tab) turns the
// picker into a recorder: Record with desktop audio / mic chips, Enter records.
// After an action the frame and the chrome fade
// away, the window stops taking input, and a thumbnail of the shot springs to
// the bottom-right corner while scripts/area-shot runs (it notifies the result).

PanelWindow {
    id: win

    required property string framePath
    property string preset: ""   // action to run as soon as there's a selection
    signal finished()
    signal recordRequested(string region)   // "record": the region to record, global

    visible: false

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer:         WlrLayer.Overlay
    WlrLayershell.namespace:     "area-picker"
    WlrLayershell.keyboardFocus: done ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
    mask: done ? noInput : null
    Region { id: noInput }

    readonly property real k:      screen ? screen.devicePixelRatio : 1   // logical → frame pixels
    readonly property real radius: 10

    // ── STATE ─────────────────────────────────────────────────────────────────
    property string kind:     "shot"   // "shot" or "record"
    property string mode:     "area"
    property bool   done:     false
    property bool   hasSel:   false
    property bool   selAnim:  false
    property real   sx: 0
    property real   sy: 0
    property real   sw: 0
    property real   sh: 0
    property bool   dragging: false
    property real   px: 0      // where the drag started
    property real   py: 0
    property real   cx: -1     // pointer
    property real   cy: -1
    property int    hover:    -1
    property var    wins:     []

    // ── OPEN ──────────────────────────────────────────────────────────────────
    // The window stays loaded between shots, so a shot only swaps the frame in
    function start(action, startMode) {
        preset = action || ""
        kind = preset === "record" ? "record" : "shot"
        mode = "area"; done = false; hasSel = false; selAnim = false; dragging = false
        hover = -1; cx = -1; cy = -1; wins = []
        landed = false; shotDone = false
        thumb.opacity = 1
        frame.source = ""
        frame.source = "file://" + framePath
        clients.running = true
        visible = true
        if (startMode && startMode !== "area") setMode(startMode)
        dim.opacity = 0; dimIn.restart()
        // Screen with an action: nothing to pick, act at once
        if (preset !== "" && hasSel) act(preset)
        toolbar.scale = 0.85; toolbarIn.restart()
    }
    function stop() {
        visible = false
        frame.source = ""
    }

    Behavior on sx { enabled: win.selAnim && !win.dragging; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on sy { enabled: win.selAnim && !win.dragging; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on sw { enabled: win.selAnim && !win.dragging; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on sh { enabled: win.selAnim && !win.dragging; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    function select(x, y, w, h) {
        selAnim = hasSel
        sx = x; sy = y; sw = w; sh = h
        hasSel = true
    }
    // A switch by hand drops the preset, so the selection waits for a click
    function setKind(k) {
        if (done || kind === k) return
        kind = k
        preset = ""
    }
    function setMode(m) {
        mode = m
        hover = -1
        // The screen's size: right after the window is shown its own isn't known yet
        if (m === "screen") select(0, 0, screen ? screen.width : width, screen ? screen.height : height)
        else hasSel = false
    }
    function winAt(x, y) {
        return wins.findIndex(w => x >= w.x && x <= w.x + w.w && y >= w.y && y <= w.y + w.h)
    }

    // ── WINDOWS (once, at open) ───────────────────────────────────────────────
    // Visible windows of the monitor's workspace, most recently focused first,
    // which is the order they're stacked in for the hit test. An open special
    // workspace sits above the regular one, so its windows come first
    Process {
        id: clients
        command: ["sh", "-c", "printf '[%s,%s]' \"$(hyprctl clients -j)\" \"$(hyprctl monitors -j)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                let list = [], mons = []
                try { [list, mons] = JSON.parse(text) } catch (e) { return }
                const mon = mons.find(m => m.name === win.screen?.name) ?? mons.find(m => m.focused)
                if (!mon) return
                const ws = mon.activeWorkspace?.name, special = mon.specialWorkspace?.name || ""
                const layer = c => c.workspace?.name === special ? 0 : 1
                const ox = win.screen ? win.screen.x : 0, oy = win.screen ? win.screen.y : 0
                win.wins = list
                    .filter(c => c.mapped && !c.hidden && (c.workspace?.name === ws || (special && c.workspace?.name === special)))
                    .sort((a, b) => layer(a) - layer(b) || a.focusHistoryID - b.focusHistoryID)
                    .map(c => ({ name: c.class || c.title || "Window",
                                 x: c.at[0] - ox, y: c.at[1] - oy, w: c.size[0], h: c.size[1] }))
            }
        }
    }

    // ── ACTION ────────────────────────────────────────────────────────────────
    readonly property string defaultAction: kind === "record" ? "record" : "copy"
    readonly property var actions: kind === "record" ? [{ id: "record", label: "Record", icon: "󰑋" }] : [
        { id: "copy", label: "Copy", icon: "󰆏" },
        { id: "save", label: "Save", icon: "󰇚" },
        { id: "edit", label: "Edit", icon: "󰏫" },
        { id: "text", label: "Text", icon: "󱄺" }
    ]

    property bool landed:  false
    property bool shotDone: false
    onLandedChanged:   if (landed && shotDone) outro.start()
    onShotDoneChanged: if (landed && shotDone) outro.start()

    function act(id) {
        if (!hasSel || done || sw < 2 || sh < 2) return
        if (id === "record" && Svc.ScreenRecorder.recording) return
        done = true
        if (id === "record") {
            const ox = screen ? screen.x : 0, oy = screen ? screen.y : 0
            recordRequested(Math.round(sw * k) + "x" + Math.round(sh * k) + "+"
                            + Math.round((sx + ox) * k) + "+" + Math.round((sy + oy) * k))
            finished()
            return
        }
        shot.isText = id === "text"
        shot.command = [Quickshell.shellDir + "/scripts/area-shot", id, framePath,
                        Math.round(sx * k), Math.round(sy * k), Math.round(sw * k), Math.round(sh * k)]
        shot.running = true
        thumb.fly()
    }

    // area-shot notifies image results itself; the OCR result comes back as a
    // line for a toast
    Process {
        id: shot
        property bool isText: false
        stdout: StdioCollector {
            onStreamFinished: {
                if (!shot.isText) return
                const line = text.trim().split("\n").pop() || "err Something went wrong"
                Svc.Toasts.show("󱄺", "Text", line.slice(line.indexOf(" ") + 1), line.startsWith("ok "), 2500)
            }
        }
        onExited: win.shotDone = true
    }

    // ── FROZEN FRAME + DIM ────────────────────────────────────────────────────
    Item {
        id: stage
        anchors.fill: parent
        opacity: win.done ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutQuad } }

        Image {
            id: frame
            anchors.fill: parent
            cache:   false
            smooth:  false
        }

        // The selection is a rounded hole in the scrim
        Shape {
            id: dim
            anchors.fill: parent
            opacity: 0
            NumberAnimation on opacity { id: dimIn; running: false; to: 1; duration: 160; easing.type: Easing.OutQuad }

            function hole(x, y, w, h, r) {
                r = Math.max(0, Math.min(r, w / 2, h / 2))
                return ` M ${x + r} ${y} L ${x + w - r} ${y} A ${r} ${r} 0 0 1 ${x + w} ${y + r}`
                     + ` L ${x + w} ${y + h - r} A ${r} ${r} 0 0 1 ${x + w - r} ${y + h}`
                     + ` L ${x + r} ${y + h} A ${r} ${r} 0 0 1 ${x} ${y + h - r}`
                     + ` L ${x} ${y + r} A ${r} ${r} 0 0 1 ${x + r} ${y} Z`
            }

            ShapePath {
                fillColor:   Qt.rgba(0, 0, 0, win.hasSel ? 0.55 : 0.38)
                strokeColor: "transparent"
                fillRule:    ShapePath.OddEvenFill
                PathSvg {
                    path: `M 0 0 L ${win.width} 0 L ${win.width} ${win.height} L 0 ${win.height} Z`
                        + (win.hasSel ? dim.hole(win.sx, win.sy, win.sw, win.sh, win.radius) : "")
                }
            }
        }

        // ── POINTER ───────────────────────────────────────────────────────────
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape:  Qt.CrossCursor
            enabled:      !win.done

            onPressed: mouse => {
                if (win.mode === "screen") return
                win.px = mouse.x; win.py = mouse.y
                win.dragging = true
            }
            onPositionChanged: mouse => {
                win.cx = mouse.x; win.cy = mouse.y
                const moved = Math.abs(mouse.x - win.px) > 4 || Math.abs(mouse.y - win.py) > 4
                if (win.dragging && win.mode === "area" && moved) {
                    win.hover = -1
                    win.select(Math.min(mouse.x, win.px), Math.min(mouse.y, win.py),
                               Math.abs(mouse.x - win.px), Math.abs(mouse.y - win.py))
                } else if (!win.dragging && win.mode !== "screen") {
                    win.hover = win.hasSel ? -1 : win.winAt(mouse.x, mouse.y)
                }
            }
            onReleased: mouse => {
                const moved = Math.abs(mouse.x - win.px) > 4 || Math.abs(mouse.y - win.py) > 4
                win.dragging = false
                if (!moved) {
                    const i = win.winAt(mouse.x, mouse.y)
                    if (i >= 0) {
                        const w = win.wins[i]
                        win.hover = -1
                        win.select(Math.max(0, w.x), Math.max(0, w.y),
                                   Math.min(w.w, win.width - w.x), Math.min(w.h, win.height - w.y))
                    }
                }
                if (win.preset !== "" && win.hasSel) win.act(win.preset)
            }
            onExited: { win.cx = -1; win.hover = -1 }
        }

        // Window under the pointer
        Rectangle {
            readonly property var w: win.hover >= 0 ? win.wins[win.hover] : null
            visible: w !== null && !win.hasSel
            x: w ? w.x : 0
            y: w ? w.y : 0
            width:  w ? w.w : 0
            height: w ? w.h : 0
            radius: win.radius
            color:  Qt.alpha(Theme.accent, 0.07)
            border.width: 2
            border.color: Qt.alpha(Theme.accent, 0.7)

            Rectangle {
                x: 8; y: 8
                width: hoverLabel.implicitWidth + 20
                height: 24
                radius: 10
                color: Theme.accent
                Text {
                    id: hoverLabel
                    anchors.centerIn: parent
                    text: (parent.parent.w ? parent.parent.w.name : "") + " · click to take the window"
                    font.family: Theme.textFont; font.pixelSize: 11; font.weight: 800
                    color: Theme.fgOnAccent
                }
            }
        }

        // Crosshair
        Item {
            anchors.fill: parent
            visible: win.cx >= 0 && !win.hasSel && win.hover < 0 && win.mode === "area"

            Rectangle { x: 0; y: Math.round(win.cy); width: parent.width; height: 1; color: Qt.alpha(Theme.accent, 0.45) }
            Rectangle { x: Math.round(win.cx); y: 0; width: 1; height: parent.height; color: Qt.alpha(Theme.accent, 0.45) }
            Rectangle {
                x: Math.min(win.cx + 12, win.width - width - 8)
                y: Math.min(win.cy + 12, win.height - height - 8)
                width: coords.implicitWidth + 16
                height: 22
                radius: 8
                color: Colors.bg
                Text {
                    id: coords
                    anchors.centerIn: parent
                    text: Math.round(win.cx * win.k) + ", " + Math.round(win.cy * win.k)
                    font.family: Theme.textFont; font.pixelSize: 10; font.weight: 700
                    font.features: { "tnum": 1 }
                    color: Theme.fgMuted
                }
            }
        }

        // Selection outline + size
        Rectangle {
            visible: win.hasSel
            x: win.sx; y: win.sy; width: win.sw; height: win.sh
            radius: win.radius
            color: "transparent"
            border.width: 2
            border.color: Theme.accent
        }
        Rectangle {
            visible: win.hasSel
            x: win.sx
            y: win.sy + win.sh + 8 + height > win.height - 80 ? win.sy - height - 8 : win.sy + win.sh + 8
            width: sizeText.implicitWidth + 20
            height: 24
            radius: 10
            color: Theme.accent
            Text {
                id: sizeText
                anchors.centerIn: parent
                text: Math.round(win.sw * win.k) + " × " + Math.round(win.sh * win.k)
                font.family: Theme.textFont; font.pixelSize: 11; font.weight: 800
                font.features: { "tnum": 1 }
                color: Theme.fgOnAccent
            }
        }

        // ── HINT ──────────────────────────────────────────────────────────────
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 52
            width: hintRow.implicitWidth + 28
            height: 30
            radius: 15
            color: Colors.bg
            border.width: 1
            border.color: Theme.border

            Row {
                id: hintRow
                anchors.centerIn: parent
                spacing: 8
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 7; height: 7; radius: 3.5; color: Theme.accent }
                Text { text: "Frozen"; font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700; color: Theme.fgMain }
                Text {
                    text: win.preset === "text"   ? "Select the text · Esc cancels"
                        : win.kind === "record"   ? (Svc.ScreenRecorder.recording ? "Already recording · stop it from the bar"
                                                                                  : "Enter records · Tab for a screenshot · Esc cancels")
                        :                           "Enter copies · Tab to record · Esc cancels"
                    font.family: Theme.textFont; font.pixelSize: 12; color: Theme.fgMuted
                }
            }
        }

        // ── TOOLBAR ───────────────────────────────────────────────────────────
        Rectangle {
            id: toolbar
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height - height - 24
            width: toolRow.implicitWidth + 12
            height: 46
            radius: 23
            color: Colors.bg
            border.width: 1
            border.color: Theme.border
            scale: 0.85
            SpringAnimation on scale { id: toolbarIn; running: false; to: 1; spring: 4.5; damping: 0.35; epsilon: 0.002 }

            // The whole bar is out of the picker's reach: no crosshair, window
            // highlight or new selection between the buttons
            MouseArea {
                anchors.fill: parent
                hoverEnabled:    true
                acceptedButtons: Qt.AllButtons
                cursorShape:     Qt.ArrowCursor
            }

            Row {
                id: toolRow
                anchors.centerIn: parent
                spacing: 6

                // Screenshot / recording
                Segmented {
                    model: [{ id: "shot", label: "Screenshot", icon: "󰄀" },
                            { id: "record", label: "Record", icon: "󰑋" }]
                    current: win.kind
                    onPicked: key => win.setKind(key)
                }

                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 1; height: 22; color: Theme.border }

                // Modes
                Segmented {
                    model: [{ id: "area", label: "Area", icon: "󰩭" },
                            { id: "window", label: "Window", icon: "󰖯" },
                            { id: "screen", label: "Screen", icon: "󰍹" }]
                    current: win.mode
                    onPicked: key => win.setMode(key)
                }

                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 1; height: 22; color: Theme.border }

                // Actions
                Repeater {
                    model: win.actions
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool usable: win.hasSel && !(modelData.id === "record" && Svc.ScreenRecorder.recording)
                        width: actContent.implicitWidth + 24
                        height: 34
                        radius: 17
                        opacity: usable ? 1 : 0.35
                        color: usable && actMouse.containsMouse ? Theme.subtleFillHover : "transparent"
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                        Row {
                            id: actContent
                            anchors.centerIn: parent
                            spacing: 6
                            Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.icon; font.family: Theme.iconFont; font.pixelSize: 14; color: Theme.accent }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.label; font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700; color: Theme.fgMain }
                        }
                        MouseArea { id: actMouse; anchors.fill: parent; hoverEnabled: true; enabled: parent.usable; cursorShape: Qt.PointingHandCursor; onClicked: win.act(modelData.id) }
                    }
                }

                // Recording options, the same ones as Dashboard → Tools
                Repeater {
                    model: win.kind === "record"
                        ? [{ id: "desktop", label: "Audio", icon: "󰕾" }, { id: "mic", label: "Mic", icon: "󰍬" }] : []
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool on: modelData.id === "mic" ? Svc.ScreenRecorder.mic : Svc.ScreenRecorder.desktopAudio
                        anchors.verticalCenter: parent.verticalCenter
                        width: optContent.implicitWidth + 22
                        height: 30
                        radius: 15
                        color: on ? Qt.alpha(Theme.accent, 0.18) : (optMouse.containsMouse ? Theme.subtleFillHover : Theme.subtleFill)
                        Behavior on color { ColorAnimation { duration: 140 } }
                        Row {
                            id: optContent
                            anchors.centerIn: parent
                            spacing: 6
                            Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.icon; font.family: Theme.iconFont; font.pixelSize: 13; color: parent.parent.on ? Theme.accent : Theme.fgMuted }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.label; font.family: Theme.textFont; font.pixelSize: 11; font.weight: 700; color: parent.parent.on ? Theme.fgMain : Theme.fgMuted }
                        }
                        MouseArea {
                            id: optMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (modelData.id === "mic") Svc.ScreenRecorder.mic = !Svc.ScreenRecorder.mic
                                       else Svc.ScreenRecorder.desktopAudio = !Svc.ScreenRecorder.desktopAudio
                        }
                    }
                }
            }
        }
    }

    // ── FLASH + THUMBNAIL ─────────────────────────────────────────────────────
    Rectangle {
        id: flash
        x: win.sx; y: win.sy; width: win.sw; height: win.sh
        radius: win.radius
        color: "white"
        opacity: 0
        NumberAnimation on opacity { id: flashAnim; running: false; from: 0.75; to: 0; duration: 450; easing.type: Easing.OutQuad }
    }

    Item {
        id: thumb
        visible: win.done
        x: win.sx; y: win.sy; width: win.sw; height: win.sh

        function fly() {
            const s = Math.min(240 / win.sw, 150 / win.sh, 1)
            const w = win.sw * s, h = win.sh * s
            flashAnim.restart()
            x = win.sx; y = win.sy; width = win.sw; height = win.sh
            // The screen's size: on an instant shot the window's isn't known yet
            flyAnim.toX = (win.screen ? win.screen.width : win.width) - w - 24
            flyAnim.toY = (win.screen ? win.screen.height : win.height) - h - 24
            flyAnim.toW = w
            flyAnim.toH = h
            flyAnim.start()
        }

        ParallelAnimation {
            id: flyAnim
            property real toX; property real toY; property real toW; property real toH
            NumberAnimation { target: thumb; property: "x";      to: flyAnim.toX; duration: 550; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
            NumberAnimation { target: thumb; property: "y";      to: flyAnim.toY; duration: 550; easing.type: Easing.OutBack; easing.overshoot: 1.2 }
            NumberAnimation { target: thumb; property: "width";  to: flyAnim.toW; duration: 550; easing.type: Easing.OutCubic }
            NumberAnimation { target: thumb; property: "height"; to: flyAnim.toH; duration: 550; easing.type: Easing.OutCubic }
            onFinished: holdTimer.start()
        }
        Timer { id: holdTimer; interval: 1600; onTriggered: win.landed = true }

        Rectangle { id: thumbMask; anchors.fill: parent; radius: 12; visible: false }
        Image {
            anchors.fill: parent
            source:  win.done ? "file://" + win.framePath : ""
            cache:   false
            sourceClipRect: Qt.rect(win.sx * win.k, win.sy * win.k, win.sw * win.k, win.sh * win.k)
            layer.enabled: true
            layer.effect: OpacityMask { maskSource: thumbMask }
        }
        Rectangle {
            anchors.fill: parent
            radius: 12
            color: "transparent"
            border.width: 2
            border.color: Theme.accent
        }
    }

    SequentialAnimation {
        id: outro
        NumberAnimation { target: thumb; property: "opacity"; to: 0; duration: 250; easing.type: Easing.InQuad }
        ScriptAction { script: win.finished() }
    }

    // ── SEGMENTED SWITCH ──────────────────────────────────────────────────────
    component Segmented: Rectangle {
        id: seg
        property var    model:   []
        property string current: ""
        signal picked(string key)

        width: segRow.implicitWidth
        height: 34
        radius: 17
        color: Theme.subtleFill
        Row {
            id: segRow
            Repeater {
                model: seg.model
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool on: seg.current === modelData.id
                    width: segContent.implicitWidth + 26
                    height: 34
                    radius: 17
                    color: on ? Theme.accent : (segMouse.containsMouse ? Theme.subtleFillHover : "transparent")
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Row {
                        id: segContent
                        anchors.centerIn: parent
                        spacing: 6
                        Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.icon; font.family: Theme.iconFont; font.pixelSize: 14; color: parent.parent.on ? Theme.fgOnAccent : Theme.fgMain }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.label; font.family: Theme.textFont; font.pixelSize: 12; font.weight: 700; color: parent.parent.on ? Theme.fgOnAccent : Theme.fgMain }
                    }
                    MouseArea { id: segMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: seg.picked(modelData.id) }
                }
            }
        }
    }

    // ── KEYS ──────────────────────────────────────────────────────────────────
    Item {
        focus: true
        Keys.onEscapePressed: if (!win.done) win.finished()
        Keys.onReturnPressed: win.act(win.preset || win.defaultAction)
        Keys.onEnterPressed:  win.act(win.preset || win.defaultAction)
        Keys.onTabPressed:    win.setKind(win.kind === "record" ? "shot" : "record")
        Keys.onPressed: event => {
            if (win.kind !== "shot" || !(event.modifiers & Qt.ControlModifier)) return
            const id = { [Qt.Key_C]: "copy", [Qt.Key_S]: "save",
                         [Qt.Key_E]: "edit", [Qt.Key_T]: "text" }[event.key]
            if (!id) return
            event.accepted = true
            win.act(id)
        }
    }
}
