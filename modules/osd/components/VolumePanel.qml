import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme
import "."

Item {
    id: root

    required property int volume
    required property bool muted
    required property bool isHeadphones
    required property bool isDragging
    required property int volMax
    required property var sizing
    required property var opacities
    required property var timingAnim
    required property color sliderColor
    required property var icons
    required property var volumeIconFn

    signal toggleMute()
    signal setVolume(int value)
    signal dragStarted()
    signal dragEnded()
    signal wheelDelta(int delta)

    RowLayout {
        anchors { fill: parent; leftMargin: root.sizing.cardMarginH; rightMargin: root.sizing.cardMarginH }
        spacing: root.sizing.cardSpacing

        Item {
            Layout.alignment:   Qt.AlignVCenter
            implicitWidth:      root.sizing.iconColW
            implicitHeight:     root.sizing.iconColH

            ColumnLayout {
                anchors.centerIn: parent
                spacing: root.sizing.icColSpacing1

                Item {
                    id: volIconWrapper
                    implicitWidth:    root.sizing.iconWrapperSize
                    implicitHeight:   root.sizing.iconWrapperSize
                    Layout.alignment: Qt.AlignHCenter

                    SequentialAnimation {
                        id: volIconPulse
                        NumberAnimation { target: volIconWrapper; property: "scale"; to: root.timingAnim.iconPulseScale; duration: root.timingAnim.iconPulse1; easing.type: Easing.OutQuad }
                        NumberAnimation { target: volIconWrapper; property: "scale"; to: 1.0; duration: root.timingAnim.iconPulse2; easing.type: Easing.OutElastic }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible:        !root.isHeadphones
                        text:           root.volumeIconFn(root.volume, root.muted)
                        font.family:    Theme.iconFont
                        font.pixelSize: root.sizing.iconSize
                        color:          root.muted ? Theme.accentRed : root.sliderColor
                        Behavior on color { ColorAnimation { duration: root.timingAnim.colorMid } }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible:        root.isHeadphones
                        text:           ""
                        font.family:    Theme.iconFont
                        font.pixelSize: root.sizing.hpImgSize
                        color:          root.muted ? Theme.accentRed : root.sliderColor
                        Behavior on color { ColorAnimation { duration: root.timingAnim.colorMid } }
                    }
                }

                Text {
                    text:             root.muted ? "muted" : root.volume + "%"
                    font.family:      Theme.textFont
                    font.pixelSize:   root.sizing.volLabelSize
                    font.weight:      Font.Bold
                    color:            root.muted ? Theme.accentRed : Theme.textSecondary
                    Layout.alignment: Qt.AlignHCenter
                    opacity:          root.opacities.valueText
                    Behavior on color { ColorAnimation { duration: root.timingAnim.colorMid } }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape:  Qt.PointingHandCursor
                onClicked:    root.toggleMute()
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: root.sizing.sliderSpacing

            Text {
                text:           "Volume"
                font.family:    Theme.textFont
                font.pixelSize: root.sizing.trackLabelSize
                font.weight:    Font.Medium
                color:          Theme.textSecondary
                opacity:        root.opacities.labelText
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: root.sizing.sliderContainerH

                OsdSlider {
                    anchors.fill: parent
                    value:        root.volume
                minimum:      0
                maximum:      root.volMax
                isDragging:   root.isDragging
                sizing:       root.sizing
                opacities:    root.opacities
                timingAnim:   root.timingAnim
                fillColor:    root.sliderColor
                useGradient:  false
                dimmedOpacity: root.muted ? 0.35 : 1.0

                onSliderValueChanged: v => root.setVolume(v)
                onDragStarted:  root.dragStarted()
                onDragEnded:    root.dragEnded()
                    onWheelDelta:   d => root.wheelDelta(d)
                }
            }
        }
    }

    Connections {
        target: root
        function onVolumeChanged() { volIconPulse.restart() }
        function onMutedChanged()  { volIconPulse.restart() }
    }
}
