import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import "../../../theme.js" as Theme
import "../../../services" as Svc

// TitleCenter — middle of the bar: the playing track (any MPRIS player that is
// playing) or, otherwise, the focused window's title.

Item {
    id: centerGroup
    required property var barPalette

    height: 34 + 2
    anchors.centerIn: parent

    // Whatever MPRIS player is playing right now
    property var    player:      Svc.Media.playing
    property bool   isPlaying:   player !== null
    property string trackTitle:  player ? player.trackTitle  : ""
    property string trackArtist: player ? player.trackArtist : ""

    width: isPlaying ? mediaRow.implicitWidth : Math.min(titleText.implicitWidth, 500)

    // Active window title
    Text {
        id: titleText
        anchors.centerIn: parent
        visible:        !parent.isPlaying
        text:           Hyprland.activeToplevel?.title ?? "Desktop"
        font.family:    Theme.textFont
        font.weight:    Font.DemiBold
        font.pixelSize: 15
        color:          Svc.TitleState.useAccentColor ? Theme.accent : barPalette.bg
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
            color:          Svc.TitleState.useAccentColor ? Theme.accent : barPalette.bg
        }

        Text {
            text:           centerGroup.trackTitle + " - " + centerGroup.trackArtist
            textFormat:     Text.StyledText
            font.family:    Theme.textFont
            font.weight:    Font.DemiBold
            font.pixelSize: 15
            color:          Svc.TitleState.useAccentColor ? Theme.accent : barPalette.bg
            Layout.maximumWidth: 350
            elide:          Text.ElideRight
        }
    }
}
