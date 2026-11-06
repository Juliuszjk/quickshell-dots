import QtQuick
import "../../../theme.js" as Theme

// HueChips — colour filters (Rose, Amber, …) by each wallpaper's first matugen
// source colour. Only colours some wallpaper has are offered; clicking the
// active one clears the filter.

Row {
    id: root

    property PickerPalette pc
    property var           hues:    []    // [{ key, label, dot }]
    property string        current: ""

    signal chosen(string key)        // "" clears

    spacing: 8

    Repeater {
        model: root.hues

        Rectangle {
            id: chip
            required property var modelData
            readonly property bool on: root.current === modelData.key

            width:        row.implicitWidth + 32
            height:       38
            radius:       height / 2
            color:        on ? root.pc.accent : root.pc.bg
            border.width: 1
            border.color: on ? root.pc.accent : root.pc.border
            Behavior on color { ColorAnimation { duration: 150 } }

            Row {
                id: row
                anchors.centerIn: parent
                spacing: 8

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 14; height: 14; radius: 7
                    color: chip.modelData.dot     // the wallpapers' own colour (data)
                }
                Text {
                    text:           chip.modelData.label
                    color:          chip.on ? root.pc.fgOnAccent : root.pc.fgMuted
                    font.family:    Theme.textFont
                    font.pixelSize: 15
                    font.weight:    600
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape:  Qt.PointingHandCursor
                onClicked:    root.chosen(chip.on ? "" : chip.modelData.key)
            }
        }
    }
}
