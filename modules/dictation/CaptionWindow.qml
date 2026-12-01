import QtQuick
import Quickshell
import Quickshell.Wayland
import Qt5Compat.GraphicalEffects
import "../../theme.js" as Theme
import "../../services" as Svc
import "../../utils"

// CaptionWindow — the small pinned caption window (mockup round 3, variant A):
// 400 px, a status line with a pulsing dot, pin and time, five lines of live
// captions (confirmed bright, partial dimmed) and round Copy / Clear /
// Stop↔Resume / Close buttons. It pops out of the drop point of a drag that
// didn't land on a field, or opens under the bar (IPC, shortcut). The voice
// test ("test" kind) uses the same card: the sentence to read in large text,
// then the word error rate and a coloured word diff, Next sentence / Close.
// A full-screen Top layer on every workspace with input only on the card, so
// the card moves inside it (header drag) without resizing the surface. It
// never takes the keyboard: the field being dictated into keeps it.

PanelWindow {
    id: win

    required property var dictation

    readonly property var svc: Svc.Dictation

    property bool   shown:   false
    property bool   closing: false
    property string kind:    "live"   // "live" | "test"

    visible: (shown || closing) && !Svc.LockState.locked

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color:         "transparent"
    // Plain geometry, not `item: card`: an item Region keeps the size it had
    // under the pop-in's Scale (0.55) and never grows with it
    mask: Region { x: card.x; y: card.y; width: win.shown ? card.width : 0; height: card.height }
    WlrLayershell.layer:         WlrLayer.Top
    WlrLayershell.namespace:     "shell-dictation"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // ── OPEN / CLOSE ──────────────────────────────────────────────────────────
    readonly property int  cardW: 400
    readonly property real minY:  Svc.BarStyle.barH + 12

    function _show(scr, k) {
        if (scr && win.screen !== scr) win.screen = scr
        win.kind = k
        win.copied = false
        closeAnim.stop()
        win.closing = false
        win.shown = true
    }
    // At a drop point (global px): the card's corner sits just above-left of it
    // and it pops out of the point
    function openAt(scr, gx, gy, k) {
        _show(scr, k)
        const lx = gx - (scr ? scr.x : 0), ly = gy - (scr ? scr.y : 0)
        card.x = win._clampX(lx - 20)
        card.y = win._clampY(ly - 20)
        _pop(lx - card.x, ly - card.y)
    }
    // Under the bar, on the right
    function openDefault(scr, k) {
        const wasShown = win.shown
        _show(scr, k)
        if (wasShown) return
        const sw = scr ? scr.width : win.width
        card.x = win._clampX(sw - win.cardW - 16, sw)
        card.y = win.minY
        _pop(card.width / 2, 0)
    }
    function close() {
        if (!win.shown) return
        if (win.svc.busy && (win.svc.mode === "window" || win.svc.mode === "test")) win.svc.cancel()
        win.shown = false
        win.closing = true
        popAnim.stop()
        closeAnim.restart()
    }

    function _clampX(x, sw) {
        const w = sw ?? (win.screen ? win.screen.width : win.width)
        return Math.max(16, Math.min(x, w - win.cardW - 16))
    }
    function _clampY(y) {
        const h = win.screen ? win.screen.height : win.height
        return Math.max(win.minY, Math.min(y, h - card.height - 16))
    }
    function _pop(ox, oy) {
        scaler.origin.x = ox; scaler.origin.y = oy
        scaler.xScale = scaler.yScale = 0.55
        card.opacity = 0
        popAnim.restart()
    }

    // A window session cancelled elsewhere (IPC, CLI) takes its window along;
    // a test keeps its result
    Connections {
        target: win.svc
        function onStateChanged() {
            if (win.shown && win.kind === "live" && win.svc.state === "idle") win.close()
        }
        function onCopied() { win.copied = true; copiedTimer.restart() }
    }

    // OutBack pop from the drop point, opacity up in the first 40 %
    ParallelAnimation {
        id: popAnim
        NumberAnimation { target: scaler; properties: "xScale,yScale"; to: 1; duration: 300; easing.type: Easing.OutBack }
        NumberAnimation { target: card; property: "opacity"; to: 1; duration: 120; easing.type: Easing.OutQuad }
    }
    ParallelAnimation {
        id: closeAnim
        NumberAnimation { target: scaler; properties: "xScale,yScale"; to: 0.9; duration: 180; easing.type: Easing.OutQuad }
        NumberAnimation { target: card; property: "opacity"; to: 0; duration: 180; easing.type: Easing.OutQuad }
        onFinished: win.closing = false
    }

    // ── STATE ─────────────────────────────────────────────────────────────────
    readonly property bool listening:    svc.listening
    readonly property bool transcribing: svc.state === "transcribing"
    readonly property bool testResult:   kind === "test" && !!svc.testResult && !listening && !transcribing
    property bool copied: false
    Timer { id: copiedTimer; interval: 1600; onTriggered: win.copied = false }

    // The dot's pulse (1.2 s) on the Motion clock, the caret's blink at 2 Hz;
    // both only while it listens and can be seen
    readonly property bool animating: shown && listening && !Svc.LockState.locked
    property real pulseT: 0
    onAnimatingChanged: animating ? Motion.acquire() : Motion.release()
    Component.onDestruction: if (animating) Motion.release()
    Connections {
        target:  Motion
        enabled: win.animating
        function onTick(dt) { win.pulseT = (win.pulseT + dt) % 1.2 }
    }
    property bool caretOn: true
    Timer {
        interval: 500
        repeat:   true
        running:  win.animating
        onTriggered: win.caretOn = !win.caretOn
        onRunningChanged: win.caretOn = true
    }

    readonly property string statusText: {
        if (transcribing) return "Finishing…"
        if (kind === "test") return testResult ? "Voice test result" : listening ? "Read this aloud" : "Voice test"
        return listening ? "Listening" : "Stopped"
    }

    // ── CARD ──────────────────────────────────────────────────────────────────
    Rectangle {
        id: card
        width:  win.cardW
        height: col.implicitHeight + 24
        color:  Colors.bg
        radius: Theme.radiusOuter
        border.width: 1
        border.color: Theme.outline
        transform: Scale { id: scaler }
        onHeightChanged: if (win.shown) y = win._clampY(y)

        Column {
            id: col
            x: 12; y: 12
            width: parent.width - 24
            spacing: 10

            // ── HEADER (drag handle) ──────────────────────────────────────────
            Item {
                width: parent.width
                height: 24

                MouseArea {
                    anchors.fill: parent
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    drag.target:    card
                    drag.threshold: 2
                    drag.minimumX:  16
                    drag.maximumX:  win.width - card.width - 16
                    drag.minimumY:  win.minY
                    drag.maximumY:  win.height - card.height - 16
                }

                Row {
                    x: 4
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8; height: 8; radius: 4
                        color:   win.listening ? Theme.accent : Theme.fgMuted
                        opacity: win.animating ? 0.675 + 0.325 * Math.cos(win.pulseT / 1.2 * 2 * Math.PI) : 1
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text:           win.statusText
                        font.family:    Theme.textFont
                        font.pixelSize: 14
                        font.weight:    Font.DemiBold
                        color:          Theme.fgMuted
                    }
                }
                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text:           "󰐃"
                        font.family:    Theme.iconFont
                        font.pixelSize: 14
                        color:          Theme.fgMuted
                        opacity:        0.7
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible:        !win.testResult
                        text:           win.svc.elapsedText
                        font.family:    Theme.textFont
                        font.pixelSize: 14
                        font.weight:    Font.DemiBold
                        font.features:  { "tnum": 1 }
                        color:          Theme.fgMuted
                    }
                }
            }

            // ── LIVE CAPTIONS (5 lines, newest at the bottom) ─────────────────
            Item {
                id: textArea
                visible: win.kind === "live"
                width:   parent.width
                height:  112
                clip:    true

                readonly property bool overflow: capEdit.contentHeight > height
                // The top 26 px fade out once the text runs past the top
                layer.enabled: overflow
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width: textArea.width; height: textArea.height
                        gradient: Gradient {
                            GradientStop { position: 0; color: "transparent" }
                            GradientStop { position: 26 / 112; color: "white" }
                        }
                    }
                }

                TextEdit {
                    id: capEdit
                    x: 4
                    anchors.bottom: parent.bottom
                    width:     parent.width - 8
                    readOnly:  true
                    enabled:   false
                    selectByMouse: false
                    activeFocusOnPress: false
                    textFormat: TextEdit.RichText
                    wrapMode:   TextEdit.Wrap
                    font.family:    Theme.textFont
                    font.pixelSize: 15
                    color: Theme.fgMuted
                    readonly property bool empty: win.svc.text === ""
                    text: empty ? Captions.esc("Say something…")
                                : "<div style='line-height:22px'>"
                                  + Captions.rich(win.svc.confirmed, win.svc.partial,
                                                  Theme.fgMain, Qt.alpha(Theme.fgMuted, 0.55)) + "</div>"
                }
                // The caret after the last word while it listens
                Rectangle {
                    readonly property rect at: capEdit.positionToRectangle(capEdit.length)
                    visible: win.listening && !capEdit.empty && win.caretOn
                    x: capEdit.x + at.x + 2
                    y: capEdit.y + at.y + (at.height - height) / 2
                    width: 2; height: 15
                    color: Theme.accent
                }
            }

            // ── VOICE TEST ────────────────────────────────────────────────────
            Column {
                visible: win.kind === "test"
                width:   parent.width
                spacing: 10

                // The sentence to read
                Text {
                    visible: !win.testResult
                    x: 4
                    width: parent.width - 8
                    text: win.svc.testSentence !== "" ? win.svc.testSentence : "Getting a sentence…"
                    wrapMode:       Text.WordWrap
                    font.family:    Theme.textFont
                    font.pixelSize: 20
                    font.weight:    Font.DemiBold
                    lineHeightMode: Text.FixedHeight
                    lineHeight:     28
                    color: win.svc.testSentence !== "" ? Theme.fgMain : Theme.fgMuted
                }
                // What it hears so far
                Text {
                    visible: !win.testResult
                    x: 4
                    width: parent.width - 8
                    text: win.svc.text !== "" ? Captions.rich(win.svc.confirmed, win.svc.partial,
                                                             Theme.fgMuted, Qt.alpha(Theme.fgMuted, 0.55))
                                              : "Say it when you're ready…"
                    textFormat:     Text.StyledText
                    wrapMode:       Text.WordWrap
                    maximumLineCount: 3
                    elide:          Text.ElideLeft
                    font.family:    Theme.textFont
                    font.pixelSize: 15
                    color:          Qt.alpha(Theme.fgMuted, 0.55)
                }

                // Result: WER and the word diff
                Row {
                    visible: win.testResult
                    x: 4
                    spacing: 10
                    Text {
                        anchors.baseline: werLabel.baseline
                        text: win.svc.testResult ? Math.round(win.svc.testResult.wer * 100) + "%" : ""
                        font.family:    Theme.textFont
                        font.pixelSize: 28
                        font.weight:    Font.Bold
                        font.features:  { "tnum": 1 }
                        color:          Theme.accent
                    }
                    Text {
                        id: werLabel
                        text:           "word error rate"
                        font.family:    Theme.textFont
                        font.pixelSize: 13
                        font.weight:    Font.DemiBold
                        color:          Theme.fgMuted
                    }
                }
                Text {
                    visible: win.testResult
                    x: 4
                    width: parent.width - 8
                    textFormat:     Text.StyledText
                    wrapMode:       Text.WordWrap
                    lineHeightMode: Text.FixedHeight
                    lineHeight:     24
                    font.family:    Theme.textFont
                    font.pixelSize: 16
                    text: {
                        const r = win.svc.testResult
                        if (!r) return ""
                        return r.diff.map(d => {
                            const op = String(d[0]), w = Captions.esc(d[1])
                            if (op === "ok")  return '<font color="' + Theme.fgMain + '">' + w + '</font>'
                            // ["sub", heard, expected]
                            if (op === "sub") return '<u><font color="' + Theme.accent + '">' + w + '</font></u>'
                                                     + (d[2] ? ' <font color="' + Qt.alpha(Theme.fgMuted, 0.55) + '">('
                                                               + Captions.esc(d[2]) + ')</font>' : "")
                            if (op === "del") return '<s><font color="' + Theme.accentRed + '">' + w + '</font></s>'
                            return '<u><font color="' + Theme.accentBlue + '">' + w + '</font></u>'
                        }).join(" ")
                    }
                }
                // Legend for the diff colours
                Text {
                    visible: win.testResult
                    x: 4
                    textFormat:     Text.StyledText
                    font.family:    Theme.textFont
                    font.pixelSize: 12
                    font.weight:    Font.DemiBold
                    color:          Theme.fgMuted
                    text: '<u><font color="' + Theme.accent + '">heard</font></u> (expected) · '
                        + '<s><font color="' + Theme.accentRed + '">missed</font></s> · '
                        + '<u><font color="' + Theme.accentBlue + '">extra</font></u>'
                }
            }

            // ── BUTTONS ───────────────────────────────────────────────────────
            Item {
                width:  parent.width
                height: 40

                Row {
                    visible: win.kind === "live"
                    spacing: 6
                    RoundButton {
                        glyph: win.copied ? "󰄬" : "󰆏"
                        tip:   win.copied ? "Copied" : "Copy"
                        on:    win.copied
                        onClicked: win.svc.copy()
                    }
                    RoundButton {
                        glyph: "󰇾"
                        tip:   "Clear"
                        onClicked: win.svc.clear()
                    }
                }
                // Next sentence after a test result
                Rectangle {
                    visible: win.testResult
                    height: 40
                    width:  nextRow.implicitWidth + 32
                    radius: 20
                    color:  nextMouse.containsMouse ? Qt.tint(Theme.accent, Theme.subtleFillHover) : Theme.accent
                    Behavior on color { ColorAnimation { duration: 150 } }
                    Row {
                        id: nextRow
                        anchors.centerIn: parent
                        spacing: 8
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "󰒭"; font.family: Theme.iconFont; font.pixelSize: 16
                            color: Theme.fgOnAccent
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Next sentence"
                            font.family: Theme.textFont; font.pixelSize: 14; font.weight: Font.DemiBold
                            color: Theme.fgOnAccent
                        }
                    }
                    MouseArea {
                        id: nextMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape:  Qt.PointingHandCursor
                        onClicked:    win.svc.start("test")
                    }
                }

                Row {
                    anchors.right: parent.right
                    spacing: 6
                    RoundButton {
                        visible: !win.testResult
                        glyph: win.listening || win.transcribing ? "󰓛" : "󰐊"
                        tip:   win.listening || win.transcribing ? "Stop" : win.kind === "test" ? "Start" : "Resume"
                        onClicked: {
                            if (win.listening) win.svc.stop()
                            else if (win.transcribing) return
                            else if (win.svc.state === "paused") win.svc.resume()
                            else win.svc.start(win.kind === "test" ? "test" : "window")
                        }
                    }
                    RoundButton {
                        glyph: "󰅖"
                        tip:   "Close"
                        onClicked: win.close()
                    }
                }
            }
        }
    }

    // 40 px round icon button with a label above it on hover
    component RoundButton: Rectangle {
        id: rb
        property string glyph: ""
        property string tip:   ""
        property bool   on:    false
        signal clicked()

        width: 40; height: 40; radius: 20
        color: on ? Theme.accent : mouse.containsMouse ? Theme.bgItemHover : Theme.bgItem
        Behavior on color { ColorAnimation { duration: 150 } }

        Text {
            anchors.centerIn: parent
            text:           rb.glyph
            font.family:    Theme.iconFont
            font.pixelSize: 18
            color:          rb.on ? Theme.fgOnAccent : Theme.fgMain
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.top
            anchors.bottomMargin: 6
            width:  tipText.implicitWidth + 16
            height: tipText.implicitHeight + 8
            radius: 8
            color:  Theme.bgItem
            opacity: mouse.containsMouse || rb.on ? 1 : 0
            visible: opacity > 0
            Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
            Text {
                id: tipText
                anchors.centerIn: parent
                text:           rb.tip
                font.family:    Theme.textFont
                font.pixelSize: 12
                font.weight:    Font.DemiBold
                color:          Theme.fgMain
            }
        }

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape:  Qt.PointingHandCursor
            onClicked:    rb.clicked()
        }
    }
}
