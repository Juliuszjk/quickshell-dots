import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../../theme.js" as Theme

Rectangle {
    id: delRoot

    required property var ctx
    property string type: "sink"

    required property int id
    required property string name
    required property string desc
    required property bool isDefault
    required property bool muted
    required property int vol
    required property bool isDragging

    width: ListView.view ? ListView.view.width : 0
    height: 72
    radius: 12
    color: Theme.bgCard
    border.width: 1
    border.color: isDefault
                  ? Qt.alpha(Theme.accent, 0.3)
                  : "transparent"

    ColumnLayout {
        anchors { fill: parent; margins: 10 }
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label {
                text: type === "app"
                      ? ctx.getAppIcon(desc)
                      : ctx.getSinkIcon(name, type === "sink")
                font.family: Theme.iconFont
                font.pixelSize: 16
                color: isDefault ? Theme.accent : Theme.fgMuted
            }
            Label {
                text: desc
                font.family: Theme.textFont
                font.pixelSize: 14
                font.weight: 800
                color: Theme.fgMain
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Rectangle {
                visible: type !== "app"
                Layout.preferredWidth: 60
                Layout.minimumWidth: 60
                height: 20
                radius: 6
                color: isDefault
                       ? Qt.alpha(Theme.accent, 0.2)
                       : (defMouse.containsMouse ? Qt.alpha(Theme.fgMain, 0.1) : "transparent")
                border.width: 1
                border.color: isDefault
                              ? Qt.alpha(Theme.accent, 0.5)
                              : Theme.border

                Label {
                    anchors.centerIn: parent
                    text: isDefault ? "Default" : "Set"
                    font.family: Theme.textFont
                    font.pixelSize: 11
                    font.weight: 800
                    color: isDefault ? Theme.accent : Theme.fgMuted
                }

                MouseArea {
                    id: defMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ctx.runCmdRefresh(ctx.cmdSetDefault(type, id))
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            // Mute toggle
            Rectangle {
                Layout.preferredWidth: 28
                Layout.minimumWidth: 28
                height: 28
                radius: 8
                color: muted
                       ? Qt.alpha(Theme.accentRed, muteMouse.containsMouse ? 0.25 : 0.15)
                       : Qt.alpha(Theme.fgMain, muteMouse.containsMouse ? 0.12 : 0.05)
                border.width: muted ? 1 : 0
                border.color: Qt.alpha(Theme.accentRed, 0.5)
                Behavior on color { ColorAnimation { duration: 120 } }

                Label {
                    anchors.centerIn: parent
                    text: muted
                          ? (type === "source" ? "󰍭" : "󰖁")
                          : (type === "source" ? "󰍬" : "󰕾")
                    font.family: Theme.iconFont
                    font.pixelSize: 16
                    color: muted ? Theme.accentRed : Theme.fgMuted
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                MouseArea {
                    id: muteMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ctx.runCmdRefresh(ctx.cmdToggleMute(type, id))
                }
            }

            Item {
                Layout.fillWidth: true
                height: 24

                Rectangle {
                    id: track
                    width: parent.width
                    height: 6
                    radius: 3
                    color: Qt.darker(Theme.bgCard, 1.2)
                    anchors.verticalCenter: parent.verticalCenter
                }

                Rectangle {
                    height: 6
                    radius: 3
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(6, track.width * (vol / 150.0))
                    color: muted ? Theme.fgMuted : Theme.accent
                    Behavior on width {
                        NumberAnimation {
                            duration: delRoot.isDragging ? 0 : 120
                            easing.type: Easing.OutQuad
                        }
                    }
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Rectangle {
                        width: 12
                        height: 12
                        radius: 6
                        color: "white"
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    }
                }

                MouseArea {
                    anchors {
                        left: parent.left
                        right: parent.right
                        verticalCenter: parent.verticalCenter
                    }
                    height: 32
                    cursorShape: Qt.PointingHandCursor
                    preventStealing: true
                    propagateComposedEvents: false

                    function apply(mx) {
                        const v = Math.round(Math.max(0, Math.min(150, (mx / track.width) * 150)))
                        delRoot.vol = v
                        ctx.runCmd(ctx.cmdSetVol(type, id, v))
                    }

                    onPressed: function(e) {
                        delRoot.isDragging = true
                        ctx.isDraggingAny = true
                        apply(e.x)
                    }
                    onPositionChanged: function(e) {
                        if (!pressed) return
                        const pt = mapToItem(track, e.x, 0)
                        apply(pt.x)
                    }
                    onReleased: function(e) {
                        delRoot.isDragging = false
                        ctx.isDraggingAny = false
                    }
                    onCanceled: {
                        delRoot.isDragging = false
                        ctx.isDraggingAny = false
                    }
                }
            }

            Label {
                text: muted ? "Muted" : vol + "%"
                font.family: Theme.textFont
                font.pixelSize: 12
                font.weight: 800
                color: muted ? Theme.accentRed : Theme.fgMuted
                Layout.preferredWidth: 40
                Layout.minimumWidth: 40
                horizontalAlignment: Text.AlignRight
            }
        }
    }
}
