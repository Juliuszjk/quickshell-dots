import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import "../../../theme.js" as Theme
import "../../../services"

Item {
    id: centerGroup
    required property var barPalette

    height: 34 + 2
    anchors.centerIn: parent

    // MPRIS player bindings
    property var    player:      Mpris.players.values[0] ?? null
    property bool   isPlaying:   player && player.playbackState === MprisPlaybackState.Playing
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
        color:          TitleState.useAccentColor ? Theme.accent : barPalette.bg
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
            color:          TitleState.useAccentColor ? Theme.accent : barPalette.bg
        }

        Text {
            text:           centerGroup.trackTitle + " - " + centerGroup.trackArtist
            textFormat:     Text.StyledText
            font.family:    Theme.textFont
            font.weight:    Font.DemiBold
            font.pixelSize: 15
            color:          TitleState.useAccentColor ? Theme.accent : barPalette.bg
            Layout.maximumWidth: 350
            elide:          Text.ElideRight
        }
    }
}
