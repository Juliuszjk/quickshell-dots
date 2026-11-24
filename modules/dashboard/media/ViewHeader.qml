import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme

// ViewHeader — head of an opened playlist, album or artist in the Media tab:
// cover (round for artists), name, a detail line, an optional `tool` (the
// playlist filter) and the shuffle and play buttons.

RowLayout {
    id: root

    property string name:  ""
    property string sub:   ""
    property string image: ""
    property string glyph: "󰲸"
    property bool   round: false
    property bool   liked: false
    property Component tool: null

    signal playRequested(bool shuffle)

    spacing: 10

    CoverArt {
        Layout.preferredWidth:  64
        Layout.preferredHeight: 64
        source: root.image
        glyph:  root.glyph
        round:  root.round
        liked:  root.liked
    }
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 0

        Text {
            Layout.fillWidth: true
            text:           root.name
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 22
            font.weight:    700
            color:          Theme.fgMain
        }
        Text {
            Layout.fillWidth: true
            text:           root.sub
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 12
            color:          Theme.fgMuted
        }
    }
    Loader {
        Layout.preferredWidth: item ? item.implicitWidth : 0
        visible:         root.tool !== null
        sourceComponent: root.tool
    }
    RoundButton {
        size:      40
        icon:      "󰒟"
        onClicked: root.playRequested(true)
    }
    RoundButton {
        size:      46
        icon:      "󰐊"
        iconSize:  24
        filled:    true
        onClicked: root.playRequested(false)
    }
}
