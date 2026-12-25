import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../../theme.js" as Theme
import "../../../../services" as Svc
import "../../../../components/widgets"

// AudioTab — Settings → Audio: playback streams, output and input devices, and a
// Configuration page with each sound card's profile (AudioConfigTab).

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    readonly property var tabs: ["Audio", "Configuration"]

    property int selectedTab: 0
    property bool isMobileView: width < 900

    AudioRoot {
        id: audioCtx
    }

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
                               ? Qt.alpha(Theme.accent, 0.18)
                               : (tabHover.containsMouse
                                  ? Qt.alpha(Theme.fgMain, 0.07)
                                  : "transparent")
                        border.width: 1
                        border.color: active
                                      ? Qt.alpha(Theme.accent, 0.45)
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
                visible: Svc.Audio.headsetProfile !== ""
                height: 36
                width: btRow.implicitWidth + 24
                radius: Theme.radiusInner
                color: btPillHover.containsMouse
                       ? Qt.alpha(Theme.accent, 0.12)
                       : "transparent"
                border.width: 1
                border.color: btPillHover.containsMouse
                              ? Qt.alpha(Theme.accent, 0.4)
                              : Theme.outline
                Behavior on color { ColorAnimation { duration: 120 } }

                RowLayout {
                    id: btRow
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        text: Svc.Audio.headsetProfile.startsWith("a2dp") ? "󰋋" : "󰍬"
                        font.family: Theme.iconFont
                        font.pixelSize: 16
                        color: Svc.Audio.headsetProfile.startsWith("a2dp") ? Theme.accent : Theme.accentRed
                    }
                    Text {
                        text: Svc.Audio.headsetProfile.startsWith("a2dp") ? "Switch to Call" : "Switch to Music"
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
                    onClicked: Svc.Audio.toggleHeadsetProfile()
                }
            }
        }

        Separator {}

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

                SectionHeader {
                    variant: "title"
                    text: "Playback (Apps)"
                }

                PlaybackTab {
                    ctx: audioCtx
                    isMobile: root.isMobileView
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                }
            }

            Separator {
                vertical: true
                visible: !root.isMobileView
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: root.isMobileView ? -1 : 40
                spacing: 20

                Separator {
                    visible: root.isMobileView
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 15

                    SectionHeader {
                        variant: "title"
                        text: "Output Devices"
                    }

                    OutputTab {
                        ctx: audioCtx
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }

                Separator {}

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 15

                    SectionHeader {
                        variant: "title"
                        text: "Input Devices"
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
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.selectedTab === 1
        }
    }
}
