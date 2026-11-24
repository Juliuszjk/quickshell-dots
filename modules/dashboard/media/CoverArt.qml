import QtQuick
import Quickshell.Widgets
import "../../../theme.js" as Theme

// CoverArt — square cover art for the Media tab, clipped to rounded corners (a
// circle with `round`). A glyph on bgItem shows until the image loads or when
// there is none; `liked` draws Liked Songs' accent tile with a heart instead.
// A failed download is tried again a few times: Spotify's CDN sometimes closes
// the connection mid-transfer ("Connection closed") and Qt doesn't retry.

ClippingRectangle {
    id: root

    property string source: ""
    property string glyph:  "󰝚"
    property bool   round:  false
    property bool   liked:  false

    readonly property bool loaded: img.status === Image.Ready
    readonly property int  retries: 3
    property int tries: 0
    onSourceChanged: root.tries = 0

    implicitWidth:  40
    implicitHeight: implicitWidth
    radius: round ? width / 2 : width >= 60 ? Theme.radiusInner : Theme.radiusInner / 2
    color:  Theme.bgItem

    Rectangle {
        anchors.fill: parent
        visible: root.liked
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0; color: Theme.accent }
            GradientStop { position: 1; color: Qt.darker(Theme.accent, 1.8) }
        }
    }

    Text {
        anchors.centerIn: parent
        visible:        !root.loaded
        text:           root.liked ? "󰋑" : root.glyph
        font.family:    Theme.iconFont
        font.pixelSize: Math.round(root.width * (root.liked ? 0.36 : 0.42))
        color:          root.liked ? Theme.fgMain : Theme.fgMuted
    }

    Image {
        id: img
        anchors.fill: parent
        source:       root.liked ? "" : root.source
        fillMode:     Image.PreserveAspectCrop
        asynchronous: true
        sourceSize:   Qt.size(Math.ceil(root.width * 2), Math.ceil(root.height * 2))
        visible:      root.loaded
        onStatusChanged: if (status === Image.Error && root.tries < root.retries) retry.restart()
    }

    // 1 s, 2 s, 4 s apart; clearing the source first makes Image load it anew
    Timer {
        id: retry
        interval: 1000 * Math.pow(2, root.tries)
        onTriggered: {
            root.tries++
            img.source = ""
            img.source = Qt.binding(() => root.liked ? "" : root.source)
        }
    }
}
