import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import "../../theme.js" as Theme

// IconTextButton — ButtonBase with a Nerd Font glyph (or image) and a label; in
// toggle mode it shows the On/Off icon, text and colours for `checked`.

ButtonBase {
    id: root

    // ── CONTENT API ───────────────────────────────────────────────────────────
    property string icon: ""
    property string text: ""
    property string iconSource: ""
    
    property color textColor: Theme.fgMain
    property color iconColor: root.textColor
    
    property string iconOff: root.icon
    property string iconOn: root.icon
    property string textOff: root.text
    property string textOn: root.text
    
    property color checkedTextColor: root.textColor
    property color checkedIconColor: root.iconColor

    readonly property string shownIcon: toggleable ? (checked ? iconOn : iconOff) : icon
    readonly property string shownText: toggleable ? (checked ? textOn : textOff) : text
    readonly property color currentTextColor: (toggleable && checked) ? checkedTextColor : textColor
    readonly property color currentIconColor: (toggleable && checked) ? checkedIconColor : iconColor

    height: 34
    implicitWidth: layout.implicitWidth + 24

    RowLayout {
        id: layout
        anchors.centerIn: parent
        spacing: 8

        Text {
            visible: root.shownIcon !== ""
            text: root.shownIcon
            font.family: Theme.iconFont
            font.pixelSize: 16
            color: root.currentIconColor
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
                color: root.currentIconColor
            }
        }

        Text {
            visible: root.shownText !== ""
            text: root.shownText
            font.family: Theme.textFont
            font.pixelSize: 15
            font.weight: 700
            color: root.currentTextColor
            Layout.alignment: Qt.AlignVCenter
        }
    }
}
