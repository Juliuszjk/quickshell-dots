import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../theme.js" as Theme
import "../../services" as Svc
import "../../utils"

// DragOverlay — what follows the pointer while the mic is dragged out of the
// bar (mockup round 3, `VAR.M`): a 32 px accent mic marker with a halo that
// breathes with the voice, and C's speech bubble above-right of it with the
// live captions (newest, unconfirmed words in accent) and a hint line from the
// daemon's probe. Over a text field it knows (`rect`), the field gets an accent
// outline and a ghost preview of the text. A full-screen Overlay layer with no
// input and no keyboard at all: the bar's pill keeps the pointer through the
// drag, and taking either here makes Hyprland end that grab. On release it plays
// its exit: a shrink into the drop point over a field, else it waits for the
// caption window and fades.

PanelWindow {
    id: win

    required property var dictation

    readonly property var  svc:      Svc.Dictation
    readonly property bool dragging: dictation.dragging

    property string exitKind: ""   // "" | "shrink" | "wait" | "fade"
    readonly property bool exiting: exitKind !== ""

    screen:  dictation.dragScreen
    visible: (dragging || exiting) && !Svc.LockState.locked

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color:         "transparent"
    mask:          Region {}
    WlrLayershell.layer:         WlrLayer.Overlay
    WlrLayershell.namespace:     "shell-dictation-drag"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // The pointer in this window
    readonly property real cx: dictation.dragX - (screen ? screen.x : 0)
    readonly property real cy: dictation.dragY - (screen ? screen.y : 0)

    // ── ENTER AND EXIT ────────────────────────────────────────────────────────
    onDraggingChanged: if (dragging) {
        exitAnim.stop(); fadeAnim.stop()
        exitKind = ""
        group.scale = 0.92; group.opacity = 0
        enterAnim.restart()
    }
    Connections {
        target: win.dictation
        function onDropped(onField) {
            enterAnim.stop()
            if (onField) { win.exitKind = "shrink"; exitAnim.restart() }
            else win.exitKind = "wait"
        }
        function onDragCancelled() { win.fadeOut() }
        function onDropPendingChanged() { if (!win.dictation.dropPending && win.exitKind === "wait") win.fadeOut() }
    }
    function fadeOut() {
        enterAnim.stop(); exitAnim.stop()
        exitKind = "fade"
        fadeAnim.restart()
    }

    ParallelAnimation {
        id: enterAnim
        NumberAnimation { target: group; property: "opacity"; to: 1; duration: 180; easing.type: Easing.OutQuad }
        NumberAnimation { target: group; property: "scale";   to: 1; duration: 240; easing.type: Easing.OutCubic }
    }
    // Over a field: marker and bubble shrink into the drop point (260 ms)
    ParallelAnimation {
        id: exitAnim
        NumberAnimation { target: group; property: "scale";   to: 0.2; duration: 260; easing.type: Easing.OutCubic }
        NumberAnimation { target: group; property: "opacity"; to: 0;   duration: 260 }
        onFinished: win.exitKind = ""
    }
    ParallelAnimation {
        id: fadeAnim
        NumberAnimation { target: group; property: "scale";   to: 0.9; duration: 180; easing.type: Easing.OutQuad }
        NumberAnimation { target: group; property: "opacity"; to: 0;   duration: 180; easing.type: Easing.OutQuad }
        onFinished: win.exitKind = ""
    }

    // ── FIELD HIGHLIGHT + GHOST PREVIEW ───────────────────────────────────────
    readonly property var probe: svc.probeResult
    readonly property var fieldRect: {
        const p = win.probe
        if (!p || !p.editable || !p.rect || !screen) return null
        const r = { x: p.rect[0] - screen.x, y: p.rect[1] - screen.y, w: p.rect[2], h: p.rect[3] }
        const inside = cx >= r.x - 8 && cx <= r.x + r.w + 8 && cy >= r.y - 8 && cy <= r.y + r.h + 8
        return inside ? r : null
    }
    readonly property bool overField: dragging && !!probe && probe.editable
    property var shownRect: ({ x: 0, y: 0, w: 0, h: 0 })
    onFieldRectChanged: if (fieldRect) shownRect = fieldRect

    Item {
        id: field
        x: win.shownRect.x; y: win.shownRect.y
        width: win.shownRect.w; height: win.shownRect.h
        opacity: win.dragging && win.fieldRect ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }

        readonly property real r: Math.min(height / 2, Theme.radiusInner)

        // The glow ring (the mockup's 6 px box-shadow spread)
        Rectangle {
            anchors.fill: parent
            anchors.margins: -6
            radius: field.r + 6
            color:  Qt.alpha(Theme.accent, 0.18)
        }
        Rectangle {
            anchors.fill: parent
            radius:       field.r
            color:        Qt.alpha(Theme.accent, 0.12)
            border.width: 2
            border.color: Theme.accent
        }
        // Caret and the text that would land after it
        Rectangle {
            id: caret
            x: 16; anchors.verticalCenter: parent.verticalCenter
            width: 3; height: Math.min(18, parent.height - 8)
            radius: 1.5
            color: Theme.accent
        }
        Text {
            anchors { left: caret.right; leftMargin: 2; right: parent.right; rightMargin: 16
                      verticalCenter: parent.verticalCenter }
            text:           win.svc.text
            elide:          Text.ElideLeft
            maximumLineCount: 1
            font.family:    Theme.textFont
            font.pixelSize: 15
            color:          Qt.tint(Theme.fgMuted, Qt.alpha(Theme.accent, 0.55))
        }
    }

    // ── MARKER + BUBBLE ───────────────────────────────────────────────────────
    // (0, 0) is the pointer; scaling shrinks into it
    Item {
        id: group
        x: win.cx; y: win.cy
        transformOrigin: Item.TopLeft
        opacity: 0

        // Bubble: its pointed corner 24 px above-right of the pointer; near a
        // screen edge it flips to the other side, the pointed corner with it
        Rectangle {
            id: bubble
            readonly property real maxTextW: 400 - 36
            readonly property bool flipX: win.cx + 24 + width > win.width - 8
            readonly property bool flipY: win.cy - 24 - height < 8
            x: flipX ? -24 - width : 24
            y: flipY ? 24 : -24 - height
            width:  Math.min(maxTextW, Math.max(measure.implicitWidth, sub.implicitWidth)) + 36
            height: 12 + textBox.height + 6 + sub.height + 12
            color:  Colors.bg
            topLeftRadius:     !flipX && flipY ? 6 : 24
            topRightRadius:    flipX && flipY ? 6 : 24
            bottomRightRadius: flipX && !flipY ? 6 : 24
            bottomLeftRadius:  !flipX && !flipY ? 6 : 24

            readonly property string capText: Captions.rich(win.svc.confirmed, win.svc.partial, Theme.fgMain, Theme.accent)

            // Unwrapped, for the bubble's width (max-content up to 400)
            Text {
                id: measure
                visible: false
                text: bubble.capText !== "" ? bubble.capText : "Listening…"
                textFormat:     Text.StyledText
                font.family:    Theme.textFont
                font.pixelSize: 16
            }

            // Newest lines at the bottom; older ones go out of the top (3 lines)
            Item {
                id: textBox
                x: 18; y: 12
                width:  bubble.width - 36
                height: Math.min(cap.height, 69)
                clip:   true

                Text {
                    id: cap
                    anchors.bottom: parent.bottom
                    width: parent.width
                    text: bubble.capText !== "" ? bubble.capText : "Listening…"
                    textFormat:       Text.StyledText
                    wrapMode:         Text.WordWrap
                    lineHeightMode:   Text.FixedHeight
                    lineHeight:       23
                    font.family:      Theme.textFont
                    font.pixelSize:   16
                    color:            bubble.capText !== "" ? Theme.fgMain : Theme.fgMuted
                }
            }

            Text {
                id: sub
                x: 18
                y: textBox.y + textBox.height + 6
                width: bubble.width - 36
                height: 18
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
                text: {
                    const p = win.probe
                    if (win.svc.state === "transcribing" || win.exitKind === "wait") return "Finishing the last words…"
                    if (win.cy < Svc.BarStyle.barH) return "Release to cancel"   // DictationPill
                    if (win.overField) return p.app ? "Release to paste into " + p.app : "Release to paste here"
                    return "Release to open a caption window"
                }
                font.family:    Theme.textFont
                font.pixelSize: 13
                font.weight:    Font.DemiBold
                color:          Theme.fgMuted
            }
        }

        // Marker: the halo grows with the voice
        Rectangle {
            x: -16; y: -16
            width: 32; height: 32; radius: 16
            color: Qt.alpha(Theme.accent, 0.28)
            scale: 1 + win.dictation.level * 0.7
        }
        Rectangle {
            x: -16; y: -16
            width: 32; height: 32; radius: 16
            color: Theme.accent

            Text {
                anchors.centerIn: parent
                text:           "󰍬"
                font.family:    Theme.iconFont
                font.pixelSize: 17
                color:          Theme.fgOnAccent
            }
        }
    }
}
