import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../utils"

// RecentPill — a recently played playlist, album or artist as a wide pill (Spotify's home
// block): cover on the left, the name, equaliser bars on the one playing, a
// play button on hover that pauses / resumes the playing one (the bars move on the shared Motion clock while it
// plays and are gone on pause). Clicking opens it, a right click asks for the context
// menu (at a scene position).

Rectangle {
    id: root

    required property var entry

    readonly property bool now:     Svc.SpotifyLibrary.contextUri !== "" && Svc.SpotifyLibrary.contextUri === root.entry.uri
    readonly property bool hovered: mouse.containsMouse || playMouse.containsMouse
    readonly property bool playing: Svc.SpotifyLibrary.isPlaying(root.entry)

    // ── EQUALISER CLOCK ───────────────────────────────────────────────────────
    readonly property bool ticking: root.playing && root.visible
    property real phase: 0
    onTickingChanged:        ticking ? Motion.acquire() : Motion.release()
    Component.onCompleted:   if (ticking) Motion.acquire()
    Component.onDestruction: if (ticking) Motion.release()

    Connections {
        target:  Motion
        enabled: root.ticking
        function onTick(dt) { root.phase += dt * 7 }
    }

    signal clicked()
    signal menuRequested(point scenePos)

    implicitHeight: 52
    radius: Theme.radiusInner
    color:  root.hovered ? Theme.subtleFillHover : Theme.subtleFill
    Behavior on color { ColorAnimation { duration: 120 } }

    MouseArea {
        id: mouse
        anchors.fill:    parent
        hoverEnabled:    true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape:     Qt.PointingHandCursor
        onClicked: (m) => {
            if (m.button === Qt.RightButton) root.menuRequested(mapToItem(null, m.x, m.y))
            else root.clicked()
        }
    }

    RowLayout {
        anchors { fill: parent; rightMargin: 10 }
        spacing: 10

        CoverArt {
            Layout.preferredWidth:  root.height
            Layout.preferredHeight: root.height
            source: root.entry.image ?? ""
            glyph:  root.entry.kind === "artist" ? "󰀄" : root.entry.kind === "album" ? "󰀥" : "󰲸"
            liked:  root.entry.id === "liked"
            radius:            0
            topLeftRadius:     root.radius
            bottomLeftRadius:  root.radius
        }

        Text {
            Layout.fillWidth: true
            text:           root.entry.name ?? ""
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 13
            font.weight:    600
            color:          root.now ? Theme.accent : Theme.fgMain
        }

        // Equaliser bars on the playing one, a play button on hover
        Item {
            Layout.preferredWidth:  32
            Layout.preferredHeight: 32

            Row {
                anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                height:  12
                spacing: 2
                opacity: root.playing && !root.hovered ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
                // Each bar bounces at its own speed and offset, so they never line up
                Repeater {
                    model: [[1.0, 0.0], [1.37, 1.9], [0.83, 3.7], [1.21, 5.3]]
                    Rectangle {
                        required property var modelData
                        anchors.bottom: parent.bottom
                        width:  3
                        height: 3 + 9 * (0.5 + 0.5 * Math.sin(root.phase * modelData[0] + modelData[1]))
                        radius: 1
                        color:  Theme.accent
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                radius:  height / 2
                color:   Theme.accent
                opacity: root.hovered ? 1 : 0
                scale:   root.hovered ? (playMouse.pressed ? 0.92 : 1) : 0.8
                Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
                Behavior on scale   { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }

                Text {
                    anchors.centerIn: parent
                    text:           root.playing ? "󰏤" : "󰐊"
                    font.family:    Theme.iconFont
                    font.pixelSize: 16
                    color:          Theme.fgOnAccent
                }
                // Left button only: a right click falls through to the pill's menu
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
    }
}
