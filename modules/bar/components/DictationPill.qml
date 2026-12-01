import QtQuick
import ".."
import Quickshell
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../../../utils"
import "../../../components" as Lib

// DictationPill — the mic in the bar's right row (mockup round 3, bar states
// from variant B): idle mic with a hint on hover, a mini scrolling waveform
// while it listens, a spinner and "Transcribing", then "Pasted" / "Copied" for
// a moment. Left click toggles dictation into the focused field; pressing and
// moving out drags the mic out (modules/dictation: the bubble, then paste or a
// caption window). Right click cancels a running session, or starts a voice
// test while idle. While the daemon is down the mic is crossed out and muted;
// after a failed session it is red and the hint shows the daemon's message.
// The spinner turns on the Motion clock and only while transcribing.

Item {
    id: root

    property var dictation: null   // modules/dictation, from Bar

    readonly property var svc: Svc.Dictation
    readonly property string phase: !svc.available ? "off"
                                  : svc.state === "transcribing" ? "transcribing"
                                  : svc.listening ? "listening"
                                  : dictation && dictation.flash !== "" ? "done"
                                  : svc.state === "paused" ? "paused"
                                  : svc.state === "error" ? "error"
                                  : "idle"
    readonly property bool active: phase !== "idle" && phase !== "off" && phase !== "error"

    width:  bg.width
    height: 34

    // ── PILL ──────────────────────────────────────────────────────────────────
    Rectangle {
        id: bg
        anchors.verticalCenter: parent.verticalCenter
        height: 34
        radius: 17
        width:  row.implicitWidth + 24
        color:  Svc.BarStyle.pillBg
        clip:   true
        scale:  mouse.pressed && !root.dragStarted ? 0.94 : 1
        Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutBack } }

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color:  mouse.containsMouse || mouse.pressed ? Theme.subtleFillHover
                  : root.active ? Theme.subtleFill : "transparent"
            Behavior on color { ColorAnimation { duration: 200; easing.type: Easing.OutQuad } }
        }

        Row {
            id: row
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text:           root.phase === "done" ? (root.dictation.flash === "Nothing heard" ? "󰍭" : "󰄬") : root.phase === "off" ? "󰍭" : "󰍬"
                font.family:    Theme.iconFont
                font.pixelSize: 18
                color:          root.active ? Theme.accent : root.phase === "off" ? Theme.fgMuted
                              : root.phase === "error" ? Theme.accentRed : Theme.fgMain
                opacity:        root.phase === "off" ? 0.6 : 1
            }

            DictationWave {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.phase === "listening"
                width:   34
                height:  18
                barW:    2
                gap:     2
                hist:    root.dictation ? root.dictation.hist : []
            }

            Lib.CircularProgress {
                anchors.verticalCenter: parent.verticalCenter
                visible:   root.phase === "transcribing"
                width:     14
                height:    14
                value:     0.75
                thickness: 2.5
                gapAngle:  0
                bgColour:  "transparent"
                fgColour:  Theme.accent
                rotation:  root.spin
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: text !== ""
                text: root.phase === "transcribing" ? "Transcribing"
                    : root.phase === "done" ? root.dictation.flash : ""
                font.family:    Theme.textFont
                font.pixelSize: 14
                font.weight:    Font.Bold
                font.features:  { "tnum": 1 }
                color:          Theme.accent
            }
        }
    }

    // The spinner: 700 ms a turn
    property real spin: 0
    readonly property bool ticking: phase === "transcribing" && !Svc.LockState.locked
    onTickingChanged: ticking ? Motion.acquire() : Motion.release()
    Component.onDestruction: if (ticking) Motion.release()
    Connections {
        target:  Motion
        enabled: root.ticking
        function onTick(dt) { root.spin = (root.spin + dt * 360 / 0.7) % 360 }
    }

    // ── POINTER ───────────────────────────────────────────────────────────────
    // A press that moves 6 px starts the drag; from then on this MouseArea keeps
    // the pointer wherever it goes and feeds global positions to modules/dictation
    // until the release. Hyprland drops the implicit grab once the pointer leaves
    // the input region over an empty desktop, so while the button is held the bar
    // takes input over the whole screen (`holding`, Bar.qml's mask)
    property bool  dragStarted: false
    readonly property bool holding: mouse.pressed
    property point pressAt:     Qt.point(0, 0)

    function globalPos(mx, my) {
        const p = mouse.mapToItem(null, mx, my)
        const scr = root.QsWindow.window?.screen
        return Qt.point(p.x + (scr ? scr.x : 0), p.y + (scr ? scr.y : 0))
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled:    true
        preventStealing: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape:     root.phase === "off" ? Qt.ArrowCursor
                       : root.dragStarted ? Qt.ClosedHandCursor : Qt.PointingHandCursor

        onPressed: (m) => {
            if (m.button !== Qt.LeftButton) return
            root.dragStarted = false
            root.pressAt = Qt.point(m.x, m.y)
        }
        onPositionChanged: (m) => {
            if (!(m.buttons & Qt.LeftButton) || !root.dictation) return
            const g = root.globalPos(m.x, m.y)
            if (root.dragStarted) { root.dictation.dragMove(g.x, g.y); return }
            if (Math.hypot(m.x - root.pressAt.x, m.y - root.pressAt.y) <= 6) return
            if (!root.dictation.canDrag()) return
            root.dragStarted = root.dictation.dragBegin(root.QsWindow.window?.screen ?? null, g.x, g.y)
        }
        onReleased: (m) => {
            if (root.dragStarted) {
                root.dragStarted = false
                // Dropped back on the bar: cancel (the overlay can't take Esc, as
                // any keyboard focus change makes Hyprland end the pointer grab,
                // and a right-click never reaches this MouseArea mid-drag)
                if (mouse.mapToItem(null, m.x, m.y).y < Svc.BarStyle.barH) {
                    root.dictation?.dragCancel()
                    return
                }
                const g = root.globalPos(m.x, m.y)
                root.dictation?.dragEnd(g.x, g.y)
                return
            }
            if (m.button === Qt.RightButton) {
                if (!root.svc.available) return
                if (root.svc.listening) root.svc.cancel()
                else if (root.dictation?.startable) root.dictation.startTest()
                return
            }
            if (m.button === Qt.LeftButton && containsMouse) root.dictation?.toggle()
        }
        onCanceled: {
            if (root.dragStarted) root.dictation?.dragCancel()
            root.dragStarted = false
        }
    }

    // ── HOVER HINT ────────────────────────────────────────────────────────────
    readonly property bool tipWanted: mouse.containsMouse && !mouse.pressed
                                      && (phase === "idle" || phase === "off" || phase === "error")
                                      && !(dictation && dictation.dragging)
    property bool tipShown: false
    onTipWantedChanged: { tipShown = false; if (tipWanted) tipDelay.restart(); else tipDelay.stop() }
    Timer { id: tipDelay; interval: 250; onTriggered: root.tipShown = true }

    Rectangle {
        id: tip
        x: root.width / 2 - 40
        y: root.height + 11 + (root.tipShown ? 0 : -6)
        width:  tipCol.implicitWidth + 24
        height: tipCol.implicitHeight + 18
        radius: 12
        color:  Colors.bg
        opacity: root.tipShown ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
        Behavior on y       { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        Column {
            id: tipCol
            x: 12; y: 9

            Row {
                spacing: 6
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text:           root.phase === "off" ? "Dictation unavailable"
                                  : root.phase === "error" ? "Dictation failed" : "Dictate"
                    font.family:    Theme.textFont
                    font.pixelSize: 13
                    font.weight:    Font.Bold
                    color:          Theme.fgMain
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.phase !== "off"
                    width:  keyText.implicitWidth + 12
                    height: keyText.implicitHeight + 2
                    radius: 6
                    color:  Theme.bgItem
                    Text {
                        id: keyText
                        anchors.centerIn: parent
                        text:           "SUPER+SHIFT+D"
                        font.family:    Theme.textFont
                        font.pixelSize: 12
                        font.weight:    Font.Bold
                        color:          Theme.fgMain
                    }
                }
            }
            Text {
                text: root.phase === "off" ? "The dictation service isn't running"
                    : root.phase === "error" && root.svc.error !== "" ? root.svc.error
                    : "Hold and drag out to place the text"
                font.family:    Theme.textFont
                font.pixelSize: 13
                lineHeightMode: Text.FixedHeight
                lineHeight:     19
                color:          Theme.fgMuted
            }
        }
    }
}
