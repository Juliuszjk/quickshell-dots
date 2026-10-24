import QtQuick
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../../../components" as Lib

// ApolloIsland — the Apollo voice assistant's capsule in the bar centre. While
// the assistant is awake it takes TitleCenter's place: a voice wave plus the
// words being heard, then the reply. A reply too long for one line grows the
// capsule into a card below the bar (the bar's surface is screen-tall and masked
// to the capsule, so the card has room). In the merged bar styles the capsule
// has no fill of its own: BarBackground's title tab follows it instead.

Item {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property int  minW:        220
    readonly property int  maxCompactW: 560
    readonly property int  expandedW:   620
    readonly property int  waveW:       64
    readonly property int  maxLines:    3
    readonly property real fillAlpha:   0.80
    readonly property bool merged:      Svc.BarStyle.merged

    // ── STATE ─────────────────────────────────────────────────────────────────
    readonly property string st:   Svc.Apollo.mode
    readonly property bool   open: Svc.Apollo.shown
    // Keep the room until the fade-out has finished
    readonly property bool   needsRoom: open || capsule.opacity > 0.01
    readonly property alias  capsule:   capsule

    readonly property string mainText: {
        if (st === "listening") return Svc.Apollo.partial !== "" ? Svc.Apollo.partial : "Listening…"
        if (st === "thinking")  return Svc.Apollo.heard !== "" ? Svc.Apollo.heard : "Thinking…"
        return Svc.Apollo.reply
    }
    readonly property bool muted:    st === "thinking" || (st === "listening" && Svc.Apollo.partial === "")
    readonly property int  textX:    Theme.padCard + waveW + Theme.padCard
    // A reply that does not fit on one line opens the card below the bar
    readonly property bool expanded: open && (st === "speaking" || st === "idle")
                                     && measure.implicitWidth > maxCompactW - textX - 16

    width:   capsule.width
    visible: needsRoom

    Text {
        id: measure
        visible:        false
        text:           root.mainText
        font.family:    Theme.textFont
        font.pixelSize: 14
        font.weight:    Font.Medium
    }

    // ── CAPSULE ───────────────────────────────────────────────────────────────
    Rectangle {
        id: capsule
        anchors.horizontalCenter: parent.horizontalCenter

        width: root.expanded ? root.expandedW
             : Math.min(root.maxCompactW, Math.max(root.minW, root.textX + measure.implicitWidth + 16))
        height: root.expanded ? Math.max(root.height, body.implicitHeight + heardLine.implicitHeight + 26)
                              : root.height
        radius: root.expanded ? Theme.radiusInner : height / 2
        color:  root.merged ? "transparent" : Qt.alpha(Theme.bgCard, root.fillAlpha)
        border.color: Qt.alpha(Theme.accent, root.st === "listening" ? 0.35 : 0.12)
        border.width: root.merged ? 0 : 1
        clip: true

        opacity: root.open ? 1 : 0
        scale:   root.open || root.merged ? 1 : 0.86

        // Springs give the liquid overshoot when it grows and shrinks
        Behavior on width   { SpringAnimation { spring: 3.2; damping: 0.32; epsilon: 0.5 } }
        Behavior on height  { SpringAnimation { spring: 3.2; damping: 0.36; epsilon: 0.5 } }
        Behavior on radius  { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: 320; easing.type: Easing.OutBack } }
        Behavior on border.color { ColorAnimation { duration: 300 } }

        Lib.VoiceWave {
            x:      Theme.padCard
            y:      (root.height - height) / 2
            width:  root.waveW
            height: 22
            color:  Theme.accent
            running: root.needsRoom
            speed:  root.st === "thinking" ? 0.5 : 1.2
            amplitude: {
                if (root.st === "listening" || root.st === "speaking") return 0.28 + Svc.Apollo.level * 0.72
                if (root.st === "thinking") return 0.14
                return 0.05
            }
        }

        // ── TEXT ──────────────────────────────────────────────────────────────
        // Expanded: what was heard, small and muted, above the full reply
        Text {
            id: heardLine
            visible:        root.expanded && Svc.Apollo.heard !== ""
            x:              root.textX
            y:              9
            width:          capsule.width - x - 16
            text:           Svc.Apollo.heard
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 12
            color:          Theme.fgMuted
            opacity:        0.8
        }

        Text {
            id: body
            x:     root.textX
            width: capsule.width - x - 16
            y: root.expanded ? heardLine.y + (heardLine.visible ? heardLine.implicitHeight + 4 : 0)
                             : (root.height - implicitHeight) / 2
            text:             root.mainText
            wrapMode:         root.expanded ? Text.WordWrap : Text.NoWrap
            maximumLineCount: root.expanded ? root.maxLines : 1
            elide: root.expanded ? Text.ElideRight : Text.ElideLeft   // live words: keep the newest visible
            font.family:    Theme.textFont
            font.pixelSize: 14
            font.weight:    Font.Medium
            color:          root.muted ? Theme.fgMuted : Theme.fgMain
            Behavior on color { ColorAnimation { duration: 200 } }
        }

        Lib.Shimmer {
            visible:    root.st === "thinking"
            continuous: visible
            color:      Theme.accent
            intensity:  0.22
            bandWidth:  90
            duration:   1300
        }
    }
}
