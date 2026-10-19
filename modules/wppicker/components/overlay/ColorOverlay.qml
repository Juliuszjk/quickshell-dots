import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import "../../../../theme.js" as Theme

// ColorOverlay — after a wallpaper is picked, shows matugen's candidate source
// colours as swatches to choose the scheme from.

Rectangle {
    id: root

    property bool   visible_: false
    property string wallpaperName: ""
    property var    previewColors: []
    property bool   loadingColors: false
    property int    selectedColorIndex: 0

    readonly property int swatchSize:   100
    readonly property int swatchRadius: 22
    readonly property int swatchGap:    20
    readonly property int hPad:         44
    readonly property int vPad:         36

    width:  swatchSize * 4 + swatchGap * 3 + hPad * 2
    height: 300

    visible:  visible_
    opacity:  visible_ ? 1.0 : 0.0
    scale:    visible_ ? 1.0 : 0.90
    Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutQuart } }
    Behavior on scale   { NumberAnimation { duration: 220; easing.type: Easing.OutQuart } }

    color:        Theme.bgCard
    radius:       Theme.radiusOuter
    border.width: 1
    border.color: Theme.border

    layer.enabled: true
    layer.effect: DropShadow {
        radius:         44
        samples:        64
        color:          Qt.rgba(0, 0, 0, 0.80)
        verticalOffset: 14
    }

    MouseArea { anchors.fill: parent }

    ColumnLayout {
        anchors {
            fill:         parent
            leftMargin:   root.hPad
            rightMargin:  root.hPad
            topMargin:    root.vPad
            bottomMargin: root.vPad
        }
        spacing: 0

        Label {
            Layout.alignment: Qt.AlignHCenter
            text:             "Source colours"
            color:            Theme.fgMuted
            font.family:      Theme.textFont
            font.pixelSize:   12
            font.weight:      600
            font.capitalization: Font.AllUppercase
            font.letterSpacing: 1.8
        }

        Item { Layout.preferredHeight: 6 }

        Label {
            Layout.alignment:    Qt.AlignHCenter
            Layout.maximumWidth: root.width - root.hPad * 2
            text:                root.wallpaperName
            color:               Theme.fgMain
            font.family:         Theme.textFont
            font.pixelSize:      17
            font.weight:         700
            elide:               Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
        }

        Item { Layout.fillHeight: true }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: root.swatchSize + 28

            Label {
                anchors.centerIn: parent
                visible:          root.loadingColors
                text:             "…"
                color:            Theme.fgMuted
                font.family:      Theme.textFont
                font.pixelSize:   30
            }

            RowLayout {
                anchors.centerIn: parent
                spacing:          root.swatchGap
                visible:          !root.loadingColors && root.previewColors.length === 4

                Repeater {
                    model: root.previewColors

                    ColumnLayout {
                        spacing: 8

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            width:            root.swatchSize
                            height:           root.swatchSize
                            radius:           root.swatchRadius
                            color:            modelData ?? "transparent"

                            scale: index === root.selectedColorIndex ? 1.10 : 1.0
                            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutQuart } }

                            layer.enabled: true
                            layer.effect: DropShadow {
                                radius:         18
                                samples:        28
                                color:          Qt.rgba(0, 0, 0, 0.55)
                                verticalOffset: 5
                            }

                            Rectangle {
                                anchors.fill:  parent
                                radius:        parent.radius
                                color:         "transparent"
                                border.width:  index === root.selectedColorIndex ? 3 : 2
                                border.color:  index === root.selectedColorIndex
                                               ? Theme.accent
                                               : Qt.rgba(1, 1, 1, 0.18)
                                Behavior on border.color { ColorAnimation { duration: 150 } }
                            }
                        }

                        Label {
                            Layout.alignment: Qt.AlignHCenter
                            text:             index.toString()
                            color:            Theme.fgMuted
                            font.family:      Theme.textFont
                            font.pixelSize:   12
                            font.weight:      600
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }
    }
}
