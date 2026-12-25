import QtQuick
import "../../theme.js" as Theme

// TabPill — one tab button of a settings page's tab bar.

Rectangle {
    id: root

    property string text:   ""
    property bool   active: false

    signal clicked()

    implicitHeight: 36
    implicitWidth:  label.implicitWidth + 24
    radius: Theme.radiusInner
    color:  active ? Qt.alpha(Theme.accent, 0.18) : area.containsMouse ? Qt.alpha(Theme.fgMain, 0.07) : "transparent"
    border.width: 1
    border.color: active ? Qt.alpha(Theme.accent, 0.45) : Theme.outline
    Behavior on color { ColorAnimation { duration: 100 } }

    Text {
        id: label
        anchors.centerIn: parent
        text:           root.text
        color:          root.active ? Theme.accent : Theme.fgMuted
        font.family:    Theme.textFont
        font.pixelSize: 14
        font.bold:      root.active
        Behavior on color { ColorAnimation { duration: 100 } }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.clicked()
    }
}
