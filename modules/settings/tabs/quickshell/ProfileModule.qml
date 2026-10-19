import QtQuick
import QtQuick.Layouts
import QtQuick.Dialogs
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import "../../../../theme.js" as Theme
import "../../../../services" as Svc

// ProfileModule — profile picture (pick, zoom and crop into assets/profile.jpg)
// and the bar title colour switch.

GridLayout {
    id: profileRoot
    Layout.alignment: Qt.AlignHCenter

    // ── RESPONSIVE STATE ──────────────────────────────────────────────────────
    readonly property bool isCompact: rootWindow.width < 1000
    columns: isCompact ? 1 : 2
    columnSpacing: 48
    rowSpacing: 24

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property string avatarPath: Svc.AvatarState.avatarPath
    readonly property int    avatarSize: 240
    readonly property real   scrollStep: 0.08

    // ── STATE ─────────────────────────────────────────────────────────────────
    property string tempSource: Svc.AvatarState.avatarUrl
    property real   zoomFactor: 1.0
    property bool   editing:    false

    function clampedZoom(z) { return Math.max(0.5, Math.min(3.0, z)) }

    Process {
        id: hostnameProc
        command: ["hostname"]
        running: true
        onExited: { if (stdout) hostnameText.text = stdout.trim() }
    }

    FileDialog {
        id: avatarDialog
        title: "Select Profile Picture"
        nameFilters: ["Images (*.png *.jpg *.jpeg)"]
        onAccepted: {
            tempSource = selectedFile.toString()
            avatarFlickable.contentX = 0
            avatarFlickable.contentY = 0
            zoomFactor = 1.0
            profileRoot.editing = true
        }
    }

    // ── AVATAR CROPPER ────────────────────────────────────────────────────────
    Item {
        id: cropperContainer
        Layout.alignment: Qt.AlignHCenter // Keep centered when stacked
        width: profileRoot.avatarSize
        height: profileRoot.avatarSize

        Rectangle {
            id: pfpMask
            anchors.fill: parent
            radius: width / 2
            visible: false
        }

        Item {
            id: grabTarget
            anchors.fill: parent
            layer.enabled: true
            layer.smooth: true
            layer.effect: OpacityMask { maskSource: pfpMask }

            Flickable {
                id: avatarFlickable
                anchors.fill: parent
                interactive: profileRoot.editing
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                contentWidth:  imgSource.width
                contentHeight: imgSource.height

                Image {
                    id: imgSource
                    source: profileRoot.editing ? profileRoot.tempSource : Svc.AvatarState.avatarUrl

                    property real imgRatio: (sourceSize.width > 0 && sourceSize.height > 0)
                                            ? sourceSize.width / sourceSize.height : 1
                    property real baseW: imgRatio > 1 ? profileRoot.avatarSize * imgRatio : profileRoot.avatarSize
                    property real baseH: imgRatio < 1 ? profileRoot.avatarSize / imgRatio : profileRoot.avatarSize

                    width:  baseW * profileRoot.zoomFactor
                    height: baseH * profileRoot.zoomFactor

                    fillMode: Image.Stretch
                    cache: false
                    asynchronous: true
                    smooth: true
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Theme.bgCard
            opacity: profileRoot.editing && (avatarFlickable.moving || avatarFlickable.flicking) ? 0.4 : 0
            Behavior on opacity { NumberAnimation { duration: 120 } }
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.color: Theme.accent
            border.width: 4
            antialiasing: true
        }

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: Theme.hoverSpotlight
            opacity: !profileRoot.editing && hoverMouseArea.containsMouse ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 150 } }

            Text {
                anchors.centerIn: parent
                text: "󰏫"
                font.family: Theme.iconFont
                font.pixelSize: 48
                color: Theme.fgMain
                opacity: parent.opacity
            }
        }

        MouseArea {
            id: hoverMouseArea
            anchors.fill: parent
            enabled: !profileRoot.editing
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: avatarDialog.open()
        }

        WheelHandler {
            enabled: profileRoot.editing
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: function(event) {
                const d = event.angleDelta.y > 0 ? profileRoot.scrollStep : -profileRoot.scrollStep
                profileRoot.zoomFactor = profileRoot.clampedZoom(profileRoot.zoomFactor + d)
            }
        }
    }

    // ── NAME + BUTTONS ────────────────────────────────────────────────────────
    ColumnLayout {
        Layout.alignment: profileRoot.isCompact ? Qt.AlignHCenter : Qt.AlignVCenter
        spacing: 16

        Text {
            id: hostnameText
            text: ""
            color: Theme.fgMain
            font.family: Theme.textFont
            font.pixelSize: profileRoot.isCompact ? 48 : 64 // Scale font slightly down on compact
            font.bold: true
            Layout.alignment: profileRoot.isCompact ? Qt.AlignHCenter : Qt.AlignLeft
        }

        Rectangle {
            id: saveBtn
            visible: profileRoot.editing
            Layout.alignment: profileRoot.isCompact ? Qt.AlignHCenter : Qt.AlignLeft
            width: 140; height: 40
            radius: Theme.radiusInner
            color: Theme.accent

            Text {
                anchors.centerIn: parent
                text: "Save Avatar"
                color: Theme.fgOnAccent
                font.family: Theme.textFont
                font.pixelSize: 15
                font.bold: true
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    grabTarget.grabToImage(function(result) {
                        result.saveToFile(profileRoot.avatarPath)
                        Svc.AvatarState.refreshAvatar()
                        profileRoot.editing = false
                        profileRoot.zoomFactor = 1.0
                    })
                }
            }
        }

        // ── TITLE COLOR TOGGLE ────────────────────────────────────────────────
        Rectangle {
            id: titleColorBtn
            Layout.alignment: profileRoot.isCompact ? Qt.AlignHCenter : Qt.AlignLeft
            width: 140; height: 40
            radius: Theme.radiusInner
            color: Svc.TitleState.useAccentColor ? Theme.accent : "transparent"
            border.color: Theme.accent
            border.width: 2

            Behavior on color { ColorAnimation { duration: 180 } }

            RowLayout {
                anchors.centerIn: parent
                spacing: 6

                Text {
                    text: "󰆊"
                    font.family: Theme.iconFont
                    font.pixelSize: 16
                    color: Svc.TitleState.useAccentColor ? Theme.fgOnAccent : Theme.accent
                    Behavior on color { ColorAnimation { duration: 180 } }
                }

                Text {
                    text: Svc.TitleState.useAccentColor ? "Accent" : "BG Color"
                    color: Svc.TitleState.useAccentColor ? Theme.fgOnAccent : Theme.accent
                    font.family: Theme.textFont
                    font.pixelSize: 14
                    font.bold: true
                    Behavior on color { ColorAnimation { duration: 180 } }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Svc.TitleState.toggle()
            }
        }
    }
}
