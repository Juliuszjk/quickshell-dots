import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import "../../../theme.js" as Theme
import "../../../services" as Svc

// TitleCenter — middle of the bar: the playing track (any MPRIS player that is
// playing) or, otherwise, the focused window's title, in a pill (merged bar
// styles: in BarBackground's title tab, which takes this item's bounds).

Item {
    id: centerGroup
    required property var barPalette

    readonly property color textColor: Svc.TitleState.useAccentColor ? Theme.accent : barPalette.textPrimary

    height: 34

    // Whatever MPRIS player is playing right now
    property var    player:      Svc.Media.playing
    property bool   isPlaying:   player !== null
    property string trackTitle:  player ? player.trackTitle  : ""
    property string trackArtist: player ? player.trackArtist : ""

    width: (isPlaying ? mediaRow.implicitWidth : Math.min(titleText.implicitWidth, 500)) + 32

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color:  barPalette.pillBg
    }

    // Active window title
    Text {
        id: titleText
        anchors.centerIn: parent
        visible:        !parent.isPlaying
        text:           Hyprland.activeToplevel?.title ?? "Desktop"
        font.family:    Theme.textFont
        font.weight:    Font.DemiBold
        font.pixelSize: 15
        color:          centerGroup.textColor
        width:          Math.min(implicitWidth, 500)
        elide:          Text.ElideRight
    }

    // Media player row
    RowLayout {
        id: mediaRow
        anchors.centerIn: parent
        visible:  parent.isPlaying
        spacing:  10

        Text {
            text:           "󰎇"
            font.family:    Theme.iconFont
            font.pixelSize: 16
            color:          centerGroup.textColor
        }

        Text {
            text:           centerGroup.trackTitle + " - " + centerGroup.trackArtist
            textFormat:     Text.StyledText
            font.family:    Theme.textFont
            font.weight:    Font.DemiBold
            font.pixelSize: 15
            color:          centerGroup.textColor
            Layout.maximumWidth: 350
            elide:          Text.ElideRight
        }
    }
}
