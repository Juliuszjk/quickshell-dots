import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../../components" as Lib
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../utils"

// AppMixer — per-app volume card over the Dashboard's media column (mockup A),
// opened by a right-click on SlidersTile's volume slider. One row per Pipewire
// stream (Svc.Audio.streams): app icon (click mutes), name and percent, with a
// slider below. The owner fills the media column with it and closes it on an
// outside click, Escape and when the drawer closes.

Rectangle {
    id: root

    property bool shown: false

    function toggle() { root.shown = !root.shown }
    function close()  { root.shown = false }

    // No fill of its own: the media tile it covers is the panel, and hides its
    // content while the card is shown (MediaTile.covered)
    radius:       Theme.radiusOuter
    color:        "transparent"

    // Pops out of the sliders' side: 220 ms OutBack scale, 150 ms fade
    opacity: root.shown ? 1 : 0
    scale:   root.shown ? 1 : 0.9
    visible: opacity > 0
    transformOrigin: Item.Left
    Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
    Behavior on scale   { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }

    // Swallows clicks and the wheel, so nothing under the card reacts
    MouseArea {
        anchors.fill:    parent
        enabled:         root.shown    // not while fading out
        acceptedButtons: Qt.AllButtons
        onWheel:         wheel => wheel.accepted = true
    }

    ColumnLayout {
        anchors { fill: parent; margins: Theme.padCard }
        spacing: Theme.gapCard

        // ── HEADER ────────────────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth:       true
            Layout.preferredHeight: Theme.itemH - Theme.padCard
            Layout.leftMargin:      4
            spacing: 8

            Text {
                Layout.fillWidth: true
                text:           "App volume"
                font.family:    Theme.textFont
                font.pixelSize: 13
                font.weight:    600
                color:          Theme.fgMain
            }

            Rectangle {
                Layout.preferredWidth:  Theme.itemH - Theme.padCard
                Layout.preferredHeight: Theme.itemH - Theme.padCard
                radius: width / 2
                color:  closeMouse.containsMouse ? Theme.subtleFillHover : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    anchors.centerIn: parent
                    text:           "󰅖"
                    font.family:    Theme.iconFont
                    font.pixelSize: 16
                    color:          closeMouse.containsMouse ? Theme.fgMain : Theme.fgMuted
                }

                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    onClicked:    root.close()
                }
            }
        }

        // ── STREAMS ───────────────────────────────────────────────────────────
        ListView {
            id: list
            Layout.fillWidth:  true
            Layout.fillHeight: true
            clip:        true
            spacing:     2
            interactive: contentHeight > height
            model:       ScriptModel { values: Svc.Audio.streams }

            delegate: Rectangle {
                id: row

                required property var modelData
                // The node goes null for a moment while a stream disappears
                readonly property var    node:  modelData
                readonly property string label: Svc.Audio.labelOf(node)
                readonly property bool   muted: node?.audio?.muted ?? false
                readonly property int    vol:   Svc.Audio.volumeOf(node)

                width:  ListView.view ? ListView.view.width : 0
                height: rowCol.implicitHeight + Theme.padCard
                radius: Theme.radiusInner
                color:  rowHover.hovered ? Theme.subtleFill : "transparent"

                HoverHandler { id: rowHover }

                ColumnLayout {
                    id: rowCol
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter
                              leftMargin: 6; rightMargin: 6 }
                    spacing: 6

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            Layout.preferredWidth: 20
                            horizontalAlignment:   Text.AlignHCenter
                            text:           Icons.forApp(row.label, "󰎆", true)
                            font.family:    Icons.fontFor(text)
                            font.pixelSize: 17
                            color:          Theme.fgMain
                            opacity:        row.muted ? 0.5 : 1

                            MouseArea {
                                anchors.fill: parent
                                cursorShape:  Qt.PointingHandCursor
                                onClicked:    Svc.Audio.toggleMute(row.node)
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            text:           row.label
                            elide:          Text.ElideRight
                            font.family:    Theme.textFont
                            font.pixelSize: 13
                            font.weight:    600
                            color:          Theme.fgMain
                            opacity:        row.muted ? 0.5 : 1
                        }
                        Text {
                            text:           row.muted ? "Muted" : row.vol + "%"
                            font.family:    Theme.textFont
                            font.pixelSize: 12
                            font.features:  { "tnum": 1 }
                            color:          Theme.fgMuted
                        }
                    }

                    Lib.TrackSlider {
                        Layout.fillWidth: true
                        value:      row.vol
                        to:         Svc.Audio.maxVolume
                        wheelStep:  5
                        fillColor:  row.muted ? Theme.fgMuted : Theme.accent
                        trackColor: Theme.bgItem
                        onMoved:    v => Svc.Audio.setVolume(row.node, Math.round(v))
                    }
                }
            }
        }
    }

    // ── EMPTY ─────────────────────────────────────────────────────────────────
    Column {
        anchors.centerIn: parent
        width:   parent.width - Theme.padCard * 2
        spacing: 8
        visible: Svc.Audio.streams.length === 0

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text:           "󰝟"
            font.family:    Theme.iconFont
            font.pixelSize: 30
            color:          Theme.fgMuted
            opacity:        0.7
        }
        Text {
            width:               parent.width
            horizontalAlignment: Text.AlignHCenter
            text:           "Nothing is playing"
            font.family:    Theme.textFont
            font.pixelSize: 14
            font.weight:    600
            color:          Theme.fgMain
        }
        Text {
            width:               parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode:       Text.WordWrap
            text:           "Apps show up here while they play sound."
            font.family:    Theme.textFont
            font.pixelSize: 13
            color:          Theme.fgMuted
        }
    }
}
