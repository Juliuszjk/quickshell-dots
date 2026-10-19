import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../../components/popouts"

ColumnLayout {
    id: tab
    required property var ctx
    spacing: 8

    Rectangle {
        Layout.fillWidth: true
        height: 72
        radius: 12
        color: ctx.shell.cBgAlt

        RowLayout {
            anchors { fill: parent; margins: 12 }
            spacing: 10

            Label {
                text: ctx.brightness < 40 ? "" : (ctx.brightness < 75 ? "Α" : "Β")
                font.family: ctx.shell.fontIcon
                font.pixelSize: 16
                color: ctx.shell.cPrimary
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true

                    Label {
                        text: "Brightness"
                        font.family: ctx.shell.fontText
                        font.pixelSize: 14
                        font.weight: 800
                        color: ctx.shell.cFg
                        Layout.fillWidth: true
                    }
                    Label {
                        text: ctx.brightness + "%"
                        font.family: ctx.shell.fontText
                        font.pixelSize: 12
                        font.weight: 800
                        color: ctx.shell.cMuted
                    }
                }

                SliderTrack {
                    Layout.fillWidth: true
                    shell: ctx.shell
                    val: ctx.brightness
                    valMin: 1
                    valMax: 100
                    dragging: ctx.briDragging
                    onSetVal: function(v) { ctx.setBrightness(v) }
                    onDragStart: function() { ctx.briDragging = true }
                    onDragEnd: function() { ctx.briDragging = false }
                }
            }
        }
    }

    SectionLabel { shell: ctx.shell; sectionText: "Night Light" }

    PillSelector {
        Layout.fillWidth: true
        ctx: tab.ctx
        model: ctx.nightModesMap
        currentValue: ctx.nightMode
        onSelected: function(v) { ctx.setNight(v) }
    }

    SectionLabel { shell: ctx.shell; sectionText: "Displays" }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        Repeater {
            model: ctx.monitors
            delegate: Rectangle {
                Layout.fillWidth: true
                height: 38
                radius: 8
                color: ctx.monitorName === modelData.name 
                       ? Qt.rgba(ctx.shell.cPrimary.r, ctx.shell.cPrimary.g, ctx.shell.cPrimary.b, 0.2) 
                       : ctx.shell.cBgAlt
                border.width: 1
                border.color: ctx.monitorName === modelData.name ? ctx.shell.cPrimary : ctx.shell.cBorder

                Label {
                    anchors.centerIn: parent
                    text: modelData.name
                    font.family: ctx.shell.fontText
                    font.pixelSize: 14
                    font.weight: ctx.monitorName === modelData.name ? 800 : 500
                    color: ctx.monitorName === modelData.name ? ctx.shell.cPrimary : ctx.shell.cFg
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ctx.selectMonitor(modelData.name)
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        height: 54
        radius: 12
        color: ctx.shell.cBgAlt
        border.width: ctx.showModes ? 1 : 0
        border.color: Qt.rgba(ctx.shell.cPrimary.r, ctx.shell.cPrimary.g, ctx.shell.cPrimary.b, 0.3)

        RowLayout {
            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
            spacing: 10

            Label {
                text: "沙"
                font.family: ctx.shell.fontIcon
                font.pixelSize: 18
                color: ctx.shell.cPrimary
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Label {
                    text: ctx.monitorName
                    font.family: ctx.shell.fontText
                    font.pixelSize: 14
                    font.weight: 800
                    color: ctx.shell.cFg
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Label {
                    text: ctx.monitorRes + "  @  " + ctx.monitorHz + " Hz"
                    font.family: ctx.shell.fontText
                    font.pixelSize: 12
                    color: ctx.shell.cMuted
                }
            }

            Label {
                text: ctx.showModes ? "" : ""
                font.family: ctx.shell.fontIcon
                font.pixelSize: 14
                color: ctx.shell.cMuted
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                ctx.shell.focusCard()
                ctx.showModes = !ctx.showModes
                if (ctx.showModes) {
                    ctx.stagedRes = ""
                    ctx.stagedHz = 0
                    if (ctx.allModes.length === 0) ctx.loadModes()
                    else ctx.updateVisibleModes()
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: configCol.implicitHeight + 24
        radius: 12
        color: ctx.shell.cBgAlt
        border.width: 1
        border.color: ctx.shell.cBorder
        visible: ctx.showModes

        ColumnLayout {
            id: configCol
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 12
            spacing: 12

            Label {
                text: "Resolution"
                color: ctx.shell.cPrimary
                font.family: ctx.shell.fontText
                font.pixelSize: 12
                font.weight: 700
            }

            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: ctx.visibleResolutions
                    delegate: Rectangle {
                        property bool isStaged: ctx.stagedRes === modelData
                        property bool isSystem: ctx.monitorRes === modelData && ctx.stagedRes === ""
                        
                        height: 28
                        width: resLabel.implicitWidth + 16
                        radius: 6
                        color: isStaged ? Qt.rgba(ctx.shell.cPrimary.r, ctx.shell.cPrimary.g, ctx.shell.cPrimary.b, 0.3) : (resHover.containsMouse ? Qt.darker(ctx.shell.cBgAlt, 1.2) : "transparent")
                        border.width: 1
                        border.color: isStaged ? ctx.shell.cPrimary : (isSystem ? Qt.rgba(ctx.shell.cPrimary.r, ctx.shell.cPrimary.g, ctx.shell.cPrimary.b, 0.5) : ctx.shell.cBorder)
                        Behavior on color { ColorAnimation { duration: 100 } }

                        Label {
                            id: resLabel
                            anchors.centerIn: parent
                            text: modelData
                            font.family: ctx.shell.fontText
                            font.pixelSize: 12
                            font.weight: (isStaged || isSystem) ? 800 : 500
                            color: (isStaged || isSystem) ? ctx.shell.cPrimary : ctx.shell.cFg
                        }

                        MouseArea {
                            id: resHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ctx.shell.focusCard()
                                ctx.selectRes(modelData)
                            }
                        }
                    }
                }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: ctx.shell.cBorder; opacity: 0.5 }

            Label {
                text: "Refresh Rate"
                color: ctx.shell.cPrimary
                font.family: ctx.shell.fontText
                font.pixelSize: 12
                font.weight: 700
            }

            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: ctx.visibleRefreshRates
                    delegate: Rectangle {
                        property bool isStaged: ctx.stagedHz === modelData
                        property bool isSystem: ctx.monitorHz === modelData && ctx.stagedHz === 0
                        
                        height: 28
                        width: hzLabel.implicitWidth + 16
                        radius: 6
                        color: isStaged ? Qt.rgba(ctx.shell.cPrimary.r, ctx.shell.cPrimary.g, ctx.shell.cPrimary.b, 0.3) : (hzHover.containsMouse ? Qt.darker(ctx.shell.cBgAlt, 1.2) : "transparent")
                        border.width: 1
                        border.color: isStaged ? ctx.shell.cPrimary : (isSystem ? Qt.rgba(ctx.shell.cPrimary.r, ctx.shell.cPrimary.g, ctx.shell.cPrimary.b, 0.5) : ctx.shell.cBorder)
                        Behavior on color { ColorAnimation { duration: 100 } }

                        Label {
                            id: hzLabel
                            anchors.centerIn: parent
                            text: modelData + " Hz"
                            font.family: ctx.shell.fontText
                            font.pixelSize: 12
                            font.weight: (isStaged || isSystem) ? 800 : 500
                            color: (isStaged || isSystem) ? ctx.shell.cPrimary : ctx.shell.cFg
                        }

                        MouseArea {
                            id: hzHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ctx.shell.focusCard()
                                ctx.selectHz(modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
