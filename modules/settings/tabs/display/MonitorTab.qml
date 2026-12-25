import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../../components/popouts"
import "../../../../theme.js" as Theme
import "../../../../components/widgets"

// MonitorTab — Display → Monitor: brightness, night light, monitor list and the
// resolution / refresh-rate picker (MonitorModes).

ColumnLayout {
    id: tab
    required property var ctx
    spacing: 8

    // One resolution or rate: picked just now (`staged`) or in use (`current`)
    component ModePill: Rectangle {
        id: pill
        property string text:    ""
        property bool   staged:  false
        property bool   current: false
        signal clicked()

        height: 28
        width:  pillLabel.implicitWidth + 16
        radius: 6
        color:  staged ? Qt.alpha(Theme.accent, 0.3) : pillArea.containsMouse ? Theme.subtleFillHover : "transparent"
        border.width: 1
        border.color: staged ? Theme.accent : current ? Qt.alpha(Theme.accent, 0.5) : Theme.border
        Behavior on color { ColorAnimation { duration: 100 } }

        Label {
            id: pillLabel
            anchors.centerIn: parent
            text:           pill.text
            font.family:    Theme.textFont
            font.pixelSize: 12
            font.weight:    pill.staged || pill.current ? 800 : 500
            color:          pill.staged || pill.current ? Theme.accent : Theme.fgMain
        }
        MouseArea {
            id: pillArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape:  Qt.PointingHandCursor
            onClicked:    pill.clicked()
        }
    }

    ValueSlider {
        Layout.fillWidth: true
        label:  "Brightness"
        icon:   ctx.brightness < 40 ? "󰃞" : ctx.brightness < 75 ? "󰃟" : "󰃠"
        unit:   "%"
        valMin: 1
        currentVal: ctx.brightness
        onMoved: v => ctx.setBrightness(v)
    }

    SectionHeader { variant: "label"; text: "Night Light" }

    PillSelector {
        Layout.fillWidth: true
        model: ctx.nightModesMap
        currentValue: ctx.nightMode
        onSelected: function(v) { ctx.setNight(v) }
    }

    SectionHeader { variant: "label"; text: "Displays" }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Repeater {
            model: ctx.monitor.monitors
            delegate: Rectangle {
                Layout.fillWidth: true
                height: 38
                radius: 8
                color: ctx.monitor.monitorName === modelData.name 
                       ? Qt.alpha(Theme.accent, 0.2) 
                       : Theme.subtleFill
                border.width: 1
                border.color: ctx.monitor.monitorName === modelData.name ? Theme.accent : Theme.border

                Label {
                    anchors.centerIn: parent
                    text: modelData.name
                    font.family: Theme.textFont
                    font.pixelSize: 14
                    font.weight: ctx.monitor.monitorName === modelData.name ? 800 : 500
                    color: ctx.monitor.monitorName === modelData.name ? Theme.accent : Theme.fgMain
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ctx.monitor.selectMonitor(modelData.name)
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        height: 54
        radius: 12
        color: Theme.subtleFill
        border.width: ctx.monitor.showModes ? 1 : 0
        border.color: Qt.alpha(Theme.accent, 0.3)

        RowLayout {
            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
            spacing: 10

            Label {
                text: "󰍹"
                font.family: Theme.iconFont
                font.pixelSize: 18
                color: Theme.accent
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Label {
                    text: ctx.monitor.monitorName
                    font.family: Theme.textFont
                    font.pixelSize: 14
                    font.weight: 800
                    color: Theme.fgMain
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Label {
                    text: ctx.monitor.monitorRes + "  @  " + ctx.monitor.monitorHz + " Hz"
                    font.family: Theme.textFont
                    font.pixelSize: 12
                    color: Theme.fgMuted
                }
            }

            Label {
                text: ctx.monitor.showModes ? "" : ""
                font.family: Theme.iconFont
                font.pixelSize: 14
                color: Theme.fgMuted
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                ctx.monitor.showModes = !ctx.monitor.showModes
                if (ctx.monitor.showModes) {
                    ctx.monitor.stagedRes = ""
                    ctx.monitor.stagedHz = 0
                    ctx.monitor.updateVisibleModes()
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: configCol.implicitHeight + 24
        radius: 12
        color: Theme.subtleFill
        border.width: 1
        border.color: Theme.border
        visible: ctx.monitor.showModes

        ColumnLayout {
            id: configCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 12
            spacing: 12

            Label {
                text: "Resolution"
                color: Theme.accent
                font.family: Theme.textFont
                font.pixelSize: 12
                font.weight: 700
            }

            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: ctx.monitor.visibleResolutions
                    delegate: ModePill {
                        required property string modelData
                        text:    modelData
                        staged:  ctx.monitor.stagedRes === modelData
                        current: ctx.monitor.monitorRes === modelData && ctx.monitor.stagedRes === ""
                        onClicked: ctx.monitor.selectRes(modelData)
                    }
                }
            }

            Separator {}

            Label {
                text: "Refresh Rate"
                color: Theme.accent
                font.family: Theme.textFont
                font.pixelSize: 12
                font.weight: 700
            }

            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: ctx.monitor.visibleRefreshRates
                    delegate: ModePill {
                        required property int modelData
                        text:    modelData + " Hz"
                        staged:  ctx.monitor.stagedHz === modelData
                        current: ctx.monitor.monitorHz === modelData && ctx.monitor.stagedHz === 0
                        onClicked: ctx.monitor.selectHz(modelData)
                    }
                }
            }
        }
    }
}
