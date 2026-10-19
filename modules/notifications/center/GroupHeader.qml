import QtQuick
import QtQuick.Layouts
import ".."
import "../../../theme.js" as Theme
import "../../../services" as Svc

// GroupHeader — collapsible app-group row in the notification center.

Rectangle {
    id: root

    property string appKey:   ""
    property string appName:  ""
    property int    count:    0
    property bool   expanded: false

    signal toggleRequested()

    radius:        14
    antialiasing:  true
    implicitHeight: 44
    color: groupHov.containsMouse ? Theme.bgItemHover : Theme.bgItem
    Behavior on color { ColorAnimation { duration: 120 } }

    RowLayout {
        anchors {
            fill:        parent
            leftMargin:  12
            rightMargin: 12
        }
        spacing: 10

        Rectangle {
            width:   28
            height:  28
            radius:  28
            color:   Theme.subtleFill
            Layout.alignment: Qt.AlignVCenter

            Text {
                anchors.centerIn: parent
                text:           Svc.NotificationService.appIconGlyph(root.appName)
                font.family:    Theme.iconFont
                font.pixelSize: 16
                color:          Theme.accent
            }
        }

        Text {
            text:           root.appName
            font.family:    Theme.textFont
            font.pixelSize: 13
            font.weight:    700
            color:          Theme.fgMain
            elide:          Text.ElideRight
            Layout.fillWidth: true
        }

        Rectangle {
            radius:        999
            color:         Qt.alpha(Theme.accent, 0.18)
            implicitHeight: 20
            implicitWidth:  cntLbl.implicitWidth + 12
            Layout.alignment: Qt.AlignVCenter

            Text {
                id:             cntLbl
                anchors.centerIn: parent
                text:           String(root.count)
                font.family:    Theme.textFont
                font.pixelSize: 11
                font.weight:    700
                color:          Theme.accent
            }
        }

        Text {
            text:           root.expanded ? "󰅃" : "󰅀"
            font.family:    Theme.iconFont
            font.pixelSize: 16
            color:          Theme.fgMuted
            Layout.alignment: Qt.AlignVCenter
            Behavior on rotation {
                SpringAnimation {
                    spring:  3
                    damping: 0.45
                    mass:    0.5
                }
            }
        }
    }

    HoverHandler { id: groupHov }

    MouseArea {
        anchors.fill: parent
        cursorShape:  Qt.PointingHandCursor
        onClicked:    root.toggleRequested()
    }
}
