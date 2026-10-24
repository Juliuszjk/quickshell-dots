import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import "../../theme.js" as Theme

// IconTextButton — ButtonBase with a Nerd Font glyph (or image) and a label.

ButtonBase {
    id: root

    // ── CONTENT API ───────────────────────────────────────────────────────────
    property string icon: ""
    property string text: ""
    property string iconSource: ""
    
    property color textColor: Theme.fgMain
    property color iconColor: root.textColor

    height: 34
    implicitWidth: layout.implicitWidth + 24

    RowLayout {
        id: layout
        anchors.centerIn: parent
        spacing: 8

        Text {
            visible: root.icon !== ""
            text: root.icon
            font.family: Theme.iconFont
            font.pixelSize: 16
            color: root.iconColor
            Layout.alignment: Qt.AlignVCenter
        }

        Item {
            visible: root.iconSource !== ""
            width: 16
            height: 16
            Layout.alignment: Qt.AlignVCenter

            Image {
                id: iSrc
                anchors.fill: parent
                source: root.iconSource
                sourceSize: Qt.size(32, 32)
                visible: false
            }
            
            ColorOverlay {
                anchors.fill: parent
                source: iSrc
                cached: true
                antialiasing: true
                color: root.iconColor
            }
        }

        Text {
            visible: root.text !== ""
            text: root.text
            font.family: Theme.textFont
            font.pixelSize: 15
            font.weight: 700
            color: root.textColor
            Layout.alignment: Qt.AlignVCenter
        }
    }
}
