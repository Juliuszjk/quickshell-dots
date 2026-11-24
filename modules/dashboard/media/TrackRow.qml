import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../utils"

// TrackRow — one track in the Media tab's lists: number (equaliser bars while it
// plays), cover, title and artists, the album when `albumWidth` > 0, and the
// length. Click plays it.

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
    readonly property bool hovered: mouse.containsMouse

    signal clicked()

    function timeStr(ms) {
        const s = Math.round(ms / 1000)
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
    }

    implicitHeight: Theme.itemH
    radius: Theme.radiusInner
    color:  root.now ? Colors.hoverPill : root.hovered ? Theme.subtleFillHover : "transparent"
    Behavior on color { ColorAnimation { duration: 120 } }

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

        Text {
            text:           root.duration > 0 ? root.timeStr(root.duration) : ""
            font.family:    Theme.textFont
            font.pixelSize: 12
            font.features:  { "tnum": 1 }
            color:          Theme.fgMuted
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.clicked()
    }
}
