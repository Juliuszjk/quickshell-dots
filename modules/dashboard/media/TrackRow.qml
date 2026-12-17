import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../utils"

// TrackRow — one track in the Media tab's lists: number (equaliser bars while it
// plays), cover, title and artists, the album when `albumWidth` > 0, and the
// length, with a heart left of it like Spotify's (filled on liked tracks, an
// outline on hover for the others; a click likes or unlikes). Click plays it;
// a right click asks for its menu (at a scene position).

Rectangle {
    id: root

    property int    number:     0    // 1-based; 0 hides the number column
    property string uri:        ""
    property string name:       ""
    property string artists:    ""
    property string album:      ""
    property real   duration:   0    // ms
    property string image:      ""
    property int    albumWidth: 0

    readonly property bool now:     root.uri !== "" && root.uri === Svc.SpotifyLibrary.nowUri
    readonly property bool hovered: mouse.containsMouse || heartMouse.containsMouse
    readonly property bool liked:   Svc.SpotifyLibrary.likedMap[root.uri] === true

    Component.onCompleted: Svc.SpotifyLibrary.wantLiked(root.uri)
    onUriChanged:          Svc.SpotifyLibrary.wantLiked(root.uri)

    signal clicked()
    signal menuRequested(point scenePos)

    function timeStr(ms) {
        const s = Math.round(ms / 1000)
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
    }

    implicitHeight: Theme.itemH
    radius: Theme.radiusInner
    color:  root.now ? Colors.hoverPill : root.hovered ? Theme.subtleFillHover : "transparent"
    Behavior on color { ColorAnimation { duration: 120 } }

    // Under the row's contents, so the heart takes its own clicks
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: (m) => {
            if (m.button === Qt.RightButton) root.menuRequested(mapToItem(null, m.x, m.y))
            else root.clicked()
        }
    }

    RowLayout {
        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
        spacing: 10

        // Number, or static equaliser bars on the playing track
        Item {
            visible: root.number > 0
            Layout.preferredWidth:  18
            Layout.preferredHeight: 12

            Text {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                visible:        !root.now
                text:           root.number
                font.family:    Theme.textFont
                font.pixelSize: 12
                font.features:  { "tnum": 1 }
                color:          Theme.fgMuted
            }
            Row {
                anchors { right: parent.right; bottom: parent.bottom }
                visible: root.now
                spacing: 2
                Repeater {
                    model: [7, 12, 5, 9]
                    Rectangle {
                        required property int modelData
                        anchors.bottom: parent.bottom
                        width:  3
                        height: modelData
                        radius: 1
                        color:  Theme.accent
                    }
                }
            }
        }

        CoverArt {
            Layout.preferredWidth:  30
            Layout.preferredHeight: 30
            source: root.image
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text:           root.name
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 13
                font.weight:    500
                color:          root.now ? Theme.accent : Theme.fgMain
            }
            Text {
                Layout.fillWidth: true
                text:           root.artists
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 12
                color:          Theme.fgMuted
            }
        }

        Text {
            visible: root.albumWidth > 0
            Layout.preferredWidth: root.albumWidth
            text:           root.album
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 12
            color:          Theme.fgMuted
        }

        Item {
            Layout.preferredWidth:  22
            Layout.preferredHeight: 22
            Layout.rightMargin:     -4
            visible: Svc.SpotifyLike.configured && root.uri.startsWith("spotify:track:")

            Text {
                id: heart
                anchors.centerIn: parent
                text:           root.liked ? "󰋑" : "󰋕"
                font.family:    Theme.iconFont
                font.pixelSize: 16
                color:          root.liked ? Theme.accent : heartMouse.containsMouse ? Theme.fgMain : Theme.fgMuted
                opacity:        root.liked || root.hovered ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
                Behavior on color   { ColorAnimation { duration: 120 } }

                // A short pop when it fills, as the Now Playing heart does
                SequentialAnimation on scale {
                    id: pop
                    running: false
                    NumberAnimation { to: 1.3; duration: 110; easing.type: Easing.OutCubic }
                    NumberAnimation { to: 1.0; duration: 220; easing.type: Easing.OutBack }
                }
            }
            MouseArea {
                id: heartMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked: {
                    if (!root.liked) pop.restart()
                    Svc.SpotifyLibrary.setLiked(root.uri, !root.liked)
                }
            }
        }

        Text {
            text:           root.duration > 0 ? root.timeStr(root.duration) : ""
            font.family:    Theme.textFont
            font.pixelSize: 12
            font.features:  { "tnum": 1 }
            color:          Theme.fgMuted
        }
    }
}
