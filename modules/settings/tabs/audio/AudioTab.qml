import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../../theme.js" as Theme

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    readonly property var tabs: ["Audio", "Configuration"]

    property int selectedTab: 0
    property bool isMobileView: width < 900

    QtObject {
        id: themeBridge
        property color cBgAlt:    Theme.bgCard
        property color cPrimary:  Theme.accent
        property color cFg:       Theme.fgMain
        property color cMuted:    Theme.fgMuted
        property color cBorder:   Theme.border
        property color cRed:      Theme.accentRed
        property string fontText: Theme.textFont
        property string fontIcon: Theme.iconFont
        property bool visible: true
    }

    AudioRoot {
        id: audioCtx
        shell: themeBridge
    }

    Component.onCompleted: audioCtx.refreshStatus()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 30
        spacing: 16

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            RowLayout {
                spacing: 6

                Repeater {
                    model: root.tabs

                    Rectangle {
                        id: tabBtn
                        required property string modelData
                        required property int    index

                        readonly property bool active: root.selectedTab === index

                        height: 36
                        width: tabLabel.implicitWidth + 24
                        radius: Theme.radiusInner
                        color: active
                               ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
                               : (tabHover.containsMouse
                                  ? Qt.rgba(Theme.fgMain.r, Theme.fgMain.g, Theme.fgMain.b, 0.07)
                                  : "transparent")
                        border.width: 1
                        border.color: active
                                      ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45)
                                      : Theme.outline
                        Behavior on color { ColorAnimation { duration: 100 } }

                        Text {
                            id: tabLabel
                            anchors.centerIn: parent
                            text: modelData
                            color: tabBtn.active ? Theme.accent : Theme.fgMuted
                            font.family: Theme.textFont
                            font.pixelSize: 14
                            font.bold: tabBtn.active
                            Behavior on color { ColorAnimation { duration: 100 } }
                        }

                        MouseArea {
                            id: tabHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectedTab = index
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                visible: audioCtx.btProfile !== ""
                height: 36
                width: btRow.implicitWidth + 24
                radius: Theme.radiusInner
                color: btPillHover.containsMouse
                       ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.12)
                       : "transparent"
                border.width: 1
                border.color: btPillHover.containsMouse
                              ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.4)
                              : Theme.outline
                Behavior on color { ColorAnimation { duration: 120 } }

                RowLayout {
                    id: btRow
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        text: audioCtx.btProfile === "a2dp" ? "󰋋" : "󰍬"
                        font.family: Theme.iconFont
                        font.pixelSize: 16
                        color: audioCtx.btProfile === "a2dp" ? Theme.accent : Theme.accentRed
                    }
                    Text {
                        text: audioCtx.btProfile === "a2dp" ? "Switch to Call" : "Switch to Music"
                        font.family: Theme.textFont
                        font.pixelSize: 13
                        font.bold: true
                        color: Theme.fgMain
                    }
                }

                MouseArea {
                    id: btPillHover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: audioCtx.toggleBtProfile()
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.outline
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columnSpacing: 30
            rowSpacing: 30
            columns: root.isMobileView ? 1 : 3
            visible: root.selectedTab === 0

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: root.isMobileView ? -1 : 60
                spacing: 15

                Text {
                    text: "Playback (Apps)"
                    color: Theme.fgMain
                    font.family: Theme.textFont
                    font.pixelSize: 22
                    font.bold: true
                }

                PlaybackTab {
                    ctx: audioCtx
                    isMobile: root.isMobileView
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }

            Rectangle {
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                color: Theme.outline
                visible: !root.isMobileView
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: root.isMobileView ? -1 : 40
                spacing: 20

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: Theme.outline
                    visible: root.isMobileView
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 15

                    Text {
                        text: "Output Devices"
                        color: Theme.fgMain
                        font.family: Theme.textFont
                        font.pixelSize: 22
                        font.bold: true
                    }

                    OutputTab {
                        ctx: audioCtx
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: Theme.outline
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 15

                    Text {
                        text: "Input Devices"
                        color: Theme.fgMain
                        font.family: Theme.textFont
                        font.pixelSize: 22
                        font.bold: true
                    }

                    InputTab {
                        ctx: audioCtx
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }
            }
        }

        AudioConfigTab {
            ctx: audioCtx
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.selectedTab === 1
        }
    }
}
