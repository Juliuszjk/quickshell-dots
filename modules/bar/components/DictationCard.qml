import QtQuick
import ".."
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../../../utils"

// DictationCard — the card under the bar while dictating into the focused field
// (click or the shortcut; mockup round 3, variant B): the voice's waveform and
// the time, then the last three lines of the text with the words still
// changing dimmed. After the final it keeps the delivered text for the pill's
// "Pasted" / "Copied" moment. Drawn in the bar's surface (Bar.qml places it),
// no input.

Rectangle {
    id: root

    property var dictation: null   // modules/dictation, from Bar

    readonly property var  svc:       Svc.Dictation
    readonly property bool shown:     !!dictation && dictation.cardShown && !Svc.LockState.locked
    readonly property bool showFinal: !!dictation && dictation.flash !== "" && !svc.busy

    width:  360
    height: col.implicitHeight + 24
    radius: Theme.radiusInner
    color:  Colors.bg
    border.width: 1
    border.color: Theme.outline

    // In: fade 200 ms, scale .92 → 1 and 8 px down, 250 ms (origin top-left)
    opacity: shown ? 1 : 0
    visible: opacity > 0
    transformOrigin: Item.TopLeft
    scale: shown ? 1 : 0.92
    transform: Translate { y: root.shown ? 0 : -8; Behavior on y { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } } }
    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }
    Behavior on scale   { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

    Column {
        id: col
        x: 12; y: 12
        width: parent.width - 24
        spacing: 8

        Row {
            width:   parent.width
            height:  28
            spacing: 10

            DictationWave {
                anchors.verticalCenter: parent.verticalCenter
                width:  parent.width - time.width - parent.spacing
                height: 28
                barW:   3
                gap:    2
                hist:   root.dictation ? root.dictation.hist : []
            }
            Text {
                id: time
                anchors.verticalCenter: parent.verticalCenter
                text:           root.svc.elapsedText
                font.family:    Theme.textFont
                font.pixelSize: 13
                font.weight:    Font.DemiBold
                font.features:  { "tnum": 1 }
                color:          Theme.fgMuted
            }
        }

        // The newest three lines; older ones go out of the top
        Item {
            width:  parent.width
            height: Math.min(cap.height, 63)
            clip:   true

            Text {
                id: cap
                anchors.bottom: parent.bottom
                width: parent.width
                readonly property string rich: root.showFinal
                    ? Captions.rich(root.dictation.flashText, "", Theme.fgMain, Theme.fgMain)
                    : Captions.rich(root.svc.confirmed, root.svc.partial, Theme.fgMain, Qt.alpha(Theme.fgMuted, 0.55))
                text:           rich !== "" ? rich : root.showFinal ? "Nothing heard" : "Listening…"
                textFormat:     Text.StyledText
                wrapMode:       Text.WordWrap
                lineHeightMode: Text.FixedHeight
                lineHeight:     21
                font.family:    Theme.textFont
                font.pixelSize: 15
                color:          Theme.fgMuted
            }
        }
    }
}
