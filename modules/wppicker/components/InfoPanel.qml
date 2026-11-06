import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import "../../../theme.js" as Theme

// InfoPanel — the selected wallpaper's name and file details, its matugen colour
// schemes (↑ ↓ or click) with the chosen one's colours as a strip, and the
// button that applies it.

Rectangle {
    id: root

    property PickerPalette pc
    property var           entry:  null
    property int           scheme: 0

    signal schemeChosen(int index)
    signal confirmed()

    readonly property var palettes: entry ? entry.palettes : []
    readonly property var shown:    palettes.length ? palettes[Math.min(scheme, palettes.length - 1)] : null

    function details(e) {
        return `${e.w}×${e.h} · ${e.ext.toUpperCase()} · ${(e.size / 1048576).toFixed(1)} MB`
    }

    implicitHeight: layout.implicitHeight + 2 * 20
    radius:         Theme.radiusOuter
    color:          pc.bg
    border.width:   1
    border.color:   pc.border
    opacity:        entry ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }

    // Clicks on the panel must not reach the picker's close-on-background
    MouseArea { anchors.fill: parent }

    component Caption: Text {
        color:               root.pc.fgMuted
        font.family:         Theme.textFont
        font.pixelSize:      12
        font.weight:         600
        font.capitalization: Font.AllUppercase
        font.letterSpacing:  1.8
    }

    RowLayout {
        id: layout
        anchors { fill: parent; leftMargin: 26; rightMargin: 20; topMargin: 20; bottomMargin: 20 }
        spacing: 28

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            Text {
                Layout.fillWidth: true
                text:             root.entry ? root.entry.name : ""
                color:            root.pc.fgMain
                elide:            Text.ElideRight
                font.family:      Theme.textFont
                font.pixelSize:   24
                font.weight:      700
            }
            Text {
                text:           root.entry ? root.details(root.entry) : ""
                color:          root.pc.fgMuted
                font.family:    Theme.textFont
                font.pixelSize: 15
                font.features:  { "tnum": 1 }
            }
            Text {
                text:           "Enter applies · Esc closes without changes"
                color:          Qt.alpha(root.pc.fgMuted, 0.7)
                font.family:    Theme.textFont
                font.pixelSize: 13
            }
        }

        ColumnLayout {
            spacing: 10
            Caption { Layout.alignment: Qt.AlignRight; text: "Colour scheme" }

            Row {
                Layout.alignment: Qt.AlignRight
                spacing: 14

                Repeater {
                    model: root.palettes

                    Column {
                        id: swatch
                        required property var modelData
                        required property int index
                        readonly property bool on: index === Math.min(root.scheme, root.palettes.length - 1)
                        spacing: 6

                        Rectangle {
                            width: 54; height: 54
                            radius:       Theme.radiusInner
                            color:        swatch.modelData.source
                            border.width: swatch.on ? 3 : 2
                            border.color: swatch.on ? root.pc.accent : Qt.alpha(root.pc.fgMain, 0.16)
                            scale:        swatch.on ? 1.1 : 1
                            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape:  Qt.PointingHandCursor
                                onClicked:    root.schemeChosen(swatch.index)
                            }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text:           swatch.index
                            color:          swatch.on ? root.pc.fgMain : root.pc.fgMuted
                            font.family:    Theme.textFont
                            font.pixelSize: 13
                            font.weight:    600
                        }
                    }
                }
            }
        }

        ColumnLayout {
            spacing: 10
            Caption { text: "Preview" }

            // The scheme's main roles, left to right: background → text; centred on
            // the swatches, with the room their numbers take below
            Item {
                implicitWidth:  150
                implicitHeight: 54
                Rectangle {
                    id: strip
                    anchors.verticalCenter: parent.verticalCenter
                    width:         parent.width
                    height:        28
                    radius:        height / 2
                    color:         "transparent"
                    layer.enabled: true
                    layer.effect:  OpacityMask { maskSource: stripMask }

                    Rectangle { id: stripMask; anchors.fill: parent; radius: parent.radius; visible: false }

                    Row {
                        anchors.fill: parent
                        Repeater {
                            model: ["bg", "bgCard", "bgItem", "accent", "accentBlue", "tertiary", "fgMain"]
                            Rectangle {
                                required property string modelData
                                width:  strip.width / 7
                                height: strip.height
                                color:  root.shown ? root.shown[modelData] : "transparent"
                                Behavior on color { ColorAnimation { duration: 260 } }
                            }
                        }
                    }
                }
            }
            Item { implicitHeight: 12 }    // the swatch numbers' row
        }

        Rectangle {
            id: keep
            implicitWidth:  keepRow.implicitWidth + 52
            implicitHeight: Theme.btnH
            radius:         height / 2
            color:          keepMouse.containsMouse ? Qt.lighter(root.pc.accent, 1.08) : root.pc.accent
            scale:          keepMouse.pressed ? 0.97 : 1
            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

            Row {
                id: keepRow
                anchors.centerIn: parent
                spacing: 10
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text:           ""
                    color:          root.pc.fgOnAccent
                    font.family:    Theme.iconFont
                    font.pixelSize: 18
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text:           "Keep"
                    color:          root.pc.fgOnAccent
                    font.family:    Theme.textFont
                    font.pixelSize: 17
                    font.weight:    700
                }
            }

            MouseArea {
                id: keepMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked:    root.confirmed()
            }
        }
    }
}
