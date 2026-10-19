import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme
import "."

Item {
    id: root

    required property int briPercent
    required property bool isDragging
    required property int briMin
    required property int briMax
    required property var sizing
    required property var opacities
    required property var timingAnim
    required property var brightnessIconFn

    signal setBrightness(int value)
    signal dragStarted()
    signal dragEnded()
    signal wheelDelta(int delta)

    RowLayout {
        anchors { fill: parent; leftMargin: root.sizing.cardMarginH; rightMargin: root.sizing.cardMarginH }
        spacing: root.sizing.cardSpacing

        ColumnLayout {
            spacing:          root.sizing.icColSpacing2
            Layout.alignment: Qt.AlignVCenter
            implicitWidth:    root.sizing.iconColW

            Text {
                id: briIconText
                text:             root.brightnessIconFn(root.briPercent)
                font.family:      Theme.iconFont
                font.pixelSize:   root.sizing.briIconBaseSize + Math.round((root.briPercent / 100) * root.sizing.briIconBoost)
                color:            Theme.accentSlider
                Layout.alignment: Qt.AlignHCenter
                Behavior on font.pixelSize { NumberAnimation { duration: root.timingAnim.colorMid; easing.type: Easing.OutQuad } }

                SequentialAnimation {
                    id: briIconPulse
                    NumberAnimation { target: briIconText; property: "scale"; to: root.timingAnim.briPulseScale; duration: root.timingAnim.iconPulse1; easing.type: Easing.OutQuad }
                    NumberAnimation { target: briIconText; property: "scale"; to: 1.0; duration: root.timingAnim.iconPulse2; easing.type: Easing.OutElastic }
                }
            }

            Text {
                text:             root.briPercent + "%"
                font.family:      Theme.textFont
                font.pixelSize:   root.sizing.briLabelSize
                font.weight:      Font.Bold
                color:            Theme.textSecondary
                Layout.alignment: Qt.AlignHCenter
                opacity:          root.opacities.valueText
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: root.sizing.sliderSpacing

            Text {
                text:           "Brightness"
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
                    value:         root.briPercent
                minimum:       root.briMin
                maximum:       root.briMax
                isDragging:    root.isDragging
                sizing:        root.sizing
                opacities:     root.opacities
                timingAnim:    root.timingAnim
                fillColor:     Theme.accentSlider
                useGradient:   true
                dimmedOpacity: 1.0

                onSliderValueChanged: v => root.setBrightness(v)
                onDragStarted:  root.dragStarted()
                onDragEnded:    root.dragEnded()
                    onWheelDelta:   d => root.wheelDelta(d)
                }
            }
        }
    }

    Connections {
        target: root
        function onBriPercentChanged() { briIconPulse.restart() }
    }
}
