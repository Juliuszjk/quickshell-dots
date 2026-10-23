import QtQuick
import "../../../../services" as Svc
import "../../../../theme.js" as Theme

// LikeButton — heart for Spotify's current track (Svc.SpotifyLike, Web API).
// Filled while the track is in Liked Songs; before the first sign-in a click
// opens the browser login. Hidden until a client id is set in private.json.

Rectangle {
    id: root

    property int size: 34

    readonly property bool liked: Svc.SpotifyLike.liked && Svc.SpotifyLike.signedIn

    visible: Svc.SpotifyLike.configured && Svc.SpotifyLike.trackId !== ""
    implicitWidth:  size
    implicitHeight: size
    radius: size / 2
    color:  mouse.containsMouse ? Qt.alpha(Theme.accent, 0.16) : "transparent"
    Behavior on color { ColorAnimation { duration: 140 } }

    Text {
        id: heart
        anchors.centerIn: parent
        text:           root.liked ? "󰋑" : "󰋕"
        font.family:    Theme.iconFont
        font.pixelSize: root.size * 0.55
        color:          root.liked ? Theme.accent : Theme.fgMuted
        opacity:        Svc.SpotifyLike.known || !Svc.SpotifyLike.signedIn ? 1 : 0.5
        Behavior on color { ColorAnimation { duration: 150 } }

        // A short pop when the heart fills
        scale: 1
        SequentialAnimation on scale {
            id: pop
            running: false
            NumberAnimation { to: 1.3; duration: 110; easing.type: Easing.OutCubic }
            NumberAnimation { to: 1.0; duration: 220; easing.type: Easing.OutBack }
        }
    }

    onLikedChanged: if (liked) pop.restart()

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    Svc.SpotifyLike.toggle()
    }
}
