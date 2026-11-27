import QtQuick
import QtQuick.Layouts
import "../../../../theme.js" as Theme

// ActionButton — the timer and stopwatch views' button: a glyph and a label on
// a filled block, accent-filled when `primary`, 40 px tall when `small`.

Rectangle {
    id: root

    property string icon:    ""
    property string text:    ""
    property bool   primary: false
    property bool   small:   false

    signal clicked()

    readonly property color _fg: primary ? Theme.fgOnAccent : Theme.fgMain

    Layout.fillWidth: true
    implicitWidth:    row.implicitWidth + 36
    implicitHeight:   small ? Theme.itemH : Theme.btnH
    radius:           Theme.radiusInner
    color:            primary ? Theme.accent : Theme.bgItemHover
    opacity:          enabled ? 1 : 0.4
    Behavior on color { ColorAnimation { duration: 150; easing.type: Easing.OutQuad } }

    transform: Scale {
        origin.x: root.width / 2; origin.y: root.height / 2
        xScale: mouse.pressed ? 1.02 : 1
        yScale: mouse.pressed ? 0.95 : 1
        Behavior on xScale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
        Behavior on yScale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
    }

    // Hover tint: dark over the accent, light over the grey
    Rectangle {
        anchors.fill: parent
        radius:  parent.radius
        color:   root.primary ? "black" : "white"
        opacity: mouse.containsMouse ? (root.primary ? 0.10 : 0.08) : 0
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8

        Text {
            visible:        root.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            text:           root.icon
            font.family:    Theme.iconFont
            font.pixelSize: 18
            color:          root._fg
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text:           root.text
            font.family:    Theme.textFont
            font.pixelSize: root.small ? 14 : 15
            font.weight:    Font.DemiBold
            color:          root._fg
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.clicked()
    }
}
