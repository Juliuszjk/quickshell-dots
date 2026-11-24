import QtQuick
import "../../../services" as Svc
import "../../../theme.js" as Theme

// PlaylistTile — one playlist in the Media tab's home: square cover, name and
// sub line. Clicking opens it, the play button that shows on hover plays it
// (or pauses / resumes the one playing), a right click asks for the context menu (at a scene position). `dim` fades
// the cover for hidden playlists.

Item {
    id: root

    required property var entry
    property bool dim: false

    readonly property bool hovered: tileMouse.containsMouse || playMouse.containsMouse

    signal clicked()
    signal menuRequested(point scenePos)

    implicitWidth:  100
    implicitHeight: width + 40

    CoverArt {
        id: cover
        width:   root.width
        height:  root.width
        source:  root.entry.image ?? ""
        glyph:   "󰲸"
        liked:   root.entry.id === "liked"
        opacity: root.dim ? 0.45 : 1

        // Black scrim + play button on hover
        Rectangle {
            anchors.fill: parent
            color:   Qt.rgba(0, 0, 0, 0.25)
            opacity: root.hovered ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
        }
    }

    Column {
        anchors { top: cover.bottom; topMargin: 6; left: parent.left; right: parent.right }
        spacing: 2

        Text {
            width:          parent.width
            text:           root.entry.name ?? ""
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 13
            font.weight:    600
            color:          root.dim ? Theme.fgMuted : Theme.fgMain
        }
        Text {
            width:          parent.width
            text:           root.entry.sub ?? ""
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 11
            color:          Theme.fgMuted
        }
    }

    MouseArea {
        id: tileMouse
        anchors.fill:    parent
        hoverEnabled:    true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape:     Qt.PointingHandCursor
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton) root.menuRequested(mapToItem(null, mouse.x, mouse.y))
            else root.clicked()
        }
    }

    Rectangle {
        anchors { right: cover.right; bottom: cover.bottom; margins: 8 }
        width:   34
        height:  34
        radius:  height / 2
        color:   Theme.accent
        opacity: root.hovered ? 1 : 0
        scale:   root.hovered ? (playMouse.pressed ? 0.92 : 1) : 0.8
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
        Behavior on scale   { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

        Text {
            anchors.centerIn: parent
            text:           Svc.SpotifyLibrary.isPlaying(root.entry) ? "󰏤" : "󰐊"
            font.family:    Theme.iconFont
            font.pixelSize: 18
            color:          Theme.fgOnAccent
        }
        // Left button only: a right click falls through to the tile's menu
        MouseArea {
            id: playMouse
            anchors.fill: parent
            enabled:      root.hovered
            hoverEnabled: true
            cursorShape:  Qt.PointingHandCursor
            onClicked:    Svc.SpotifyLibrary.playOrToggle(root.entry)
        }
    }
}
