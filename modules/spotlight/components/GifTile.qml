import QtQuick
import "../../../theme.js" as Theme

// GifTile — one sticker in the /gif grid: the first frame as a still image, the
// animation only while `animate` (the selected tile), a star badge on favourites
// (and on hover, to toggle) and a GIF badge on animated stickers. Selection looks
// like the wallpaper picker's: highlight fill plus an accent outline with a gap.

Item {
    id: root

    required property var    sticker
    required property string thumb
    required property real   size
    property bool isSelected: false
    property bool animate:    false

    signal hovered()
    signal clicked()
    signal starClicked()

    width:  size
    height: size

    readonly property bool playing: anim.status === Image.Ready

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusInner
        color:  root.isSelected ? Theme.hoverSpotlight
              : mouse.containsMouse ? Theme.subtleFillHover : Theme.subtleFill
        Behavior on color { ColorAnimation { duration: 120; easing.type: Easing.OutQuad } }
    }

    // A still WebP decodes to its first frame; hidden under the animation once it plays,
    // or its frame would show through the transparent parts
    Image {
        anchors.centerIn: parent
        width:  root.size * 0.86
        height: width
        fillMode:     Image.PreserveAspectFit
        source:       root.thumb
        asynchronous: true
        visible:      !root.playing
    }

    AnimatedImage {
        id: anim
        anchors.centerIn: parent
        width:  root.size * 0.86
        height: width
        fillMode: Image.PreserveAspectFit
        source:   root.animate && root.sticker.animated ? root.thumb : ""
        playing:  true
        asynchronous: true
    }

    Rectangle {
        anchors { fill: parent; margins: -4 }
        visible:      root.isSelected
        radius:       Theme.radiusInner + 4
        color:        "transparent"
        border.width: 2
        border.color: Theme.accent
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onPositionChanged: root.hovered()
        onClicked:         root.clicked()
    }

    // ── BADGES ────────────────────────────────────────────────────────────────
    Rectangle {
        anchors { top: parent.top; right: parent.right; margins: 4 }
        width: 18; height: 18; radius: 9
        visible: root.sticker.favorite || mouse.containsMouse || star.containsMouse
        color:   Qt.alpha(Theme.bgCard, 0.72)
        Text {
            anchors.centerIn: parent
            text:           root.sticker.favorite ? "󰓎" : "󰓒"
            font.family:    Theme.iconFont
            font.pixelSize: 12
            color:          root.sticker.favorite ? Theme.accent : Theme.fgMuted
        }
        MouseArea {
            id: star
            anchors.fill: parent
            hoverEnabled: true
            cursorShape:  Qt.PointingHandCursor
            onClicked:    root.starClicked()
        }
    }

    Rectangle {
        anchors { left: parent.left; bottom: parent.bottom; margins: 5 }
        visible: root.sticker.animated
        width:  gifText.implicitWidth + 8
        height: gifText.implicitHeight + 2
        radius: 4
        color:  root.isSelected ? Theme.accent : Qt.alpha(Theme.bgCard, 0.72)
        Text {
            id: gifText
            anchors.centerIn: parent
            text:               "GIF"
            font.family:        Theme.textFont
            font.pixelSize:     9
            font.weight:        Font.ExtraBold
            font.letterSpacing: 0.5
            color:              root.isSelected ? Theme.fgOnAccent : Theme.fgMuted
        }
    }
}
