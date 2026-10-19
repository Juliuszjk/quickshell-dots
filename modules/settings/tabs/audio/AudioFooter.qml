import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// BT call/music toggle — only visible when a Bluetooth card is active
Item {
    required property var ctx

    implicitHeight: btToggleRect.visible ? btToggleRect.height : 0
    Layout.fillWidth: true

    Rectangle {
        id: btToggleRect
        visible: ctx.btProfile !== ""
        width: parent.width
        height: 38
        radius: 12

        property bool hovered: btMouse.containsMouse && !ctx.isDraggingAny

        color: hovered
               ? Qt.rgba(ctx.shell.cPrimary.r, ctx.shell.cPrimary.g, ctx.shell.cPrimary.b, 0.10)
               : "transparent"
        border.width: 1
        border.color: hovered
                      ? Qt.rgba(ctx.shell.cPrimary.r, ctx.shell.cPrimary.g, ctx.shell.cPrimary.b, 0.35)
                      : ctx.shell.cBorder
        Behavior on color { ColorAnimation { duration: 120 } }

        RowLayout {
            anchors.centerIn: parent
            spacing: 8

            Label {
                text: ctx.btProfile === "a2dp" ? "󰋋" : "󰍬"
                font.family: ctx.shell.fontIcon
                font.pixelSize: 18
                color: ctx.btProfile === "a2dp" ? ctx.shell.cPrimary : ctx.shell.cRed
            }
            Label {
                text: ctx.btProfile === "a2dp" ? "Switch to Call" : "Switch to Music"
                font.family: ctx.shell.fontText
                font.pixelSize: 13
                font.weight: 800
                color: ctx.shell.cFg
            }
        }

        MouseArea {
            id: btMouse
            anchors.fill: parent
            hoverEnabled: !ctx.isDraggingAny
            cursorShape: Qt.PointingHandCursor
            onClicked: ctx.toggleBtProfile()
        }
    }
}
