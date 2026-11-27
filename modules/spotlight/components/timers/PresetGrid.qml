import QtQuick
import QtQuick.Layouts
import "../../../../theme.js" as Theme
import "../../../../services" as Svc
import "../../../../components" as Lib
import "../../../../utils"

// PresetGrid — presets (filled tiles) and recent durations (outlined) in four
// columns: name and length, a sequence also its step count and a bar of its
// steps. Click starts one; × on hover, right click or Del removes a preset
// (TimerView offers an undo). `view.hot` marks the keyboard position. Reads
// `view`'s helpers (TimerView).

ColumnLayout {
    id: root

    required property var view
    readonly property int columns: grid.columns

    spacing: 8

    RowLayout {
        Layout.fillWidth:   true
        Layout.leftMargin:  4
        Layout.rightMargin: 4
        Layout.topMargin:   2

        Text {
            Layout.fillWidth: true
            text:               "PRESETS"
            font.family:        Theme.textFont
            font.pixelSize:     11
            font.weight:        Font.Medium
            font.letterSpacing: 1
            color:              Theme.fgMuted
            opacity:            0.6
        }
        Text {
            text:               "RIGHT-CLICK OR DEL REMOVES"
            font.family:        Theme.textFont
            font.pixelSize:     11
            font.weight:        Font.Medium
            font.letterSpacing: 1
            color:              Theme.fgMuted
            opacity:            0.45
        }
    }

    Grid {
        id: grid
        Layout.fillWidth: true
        columns: 4
        spacing: 8

        readonly property real tileW: (width - spacing * (columns - 1)) / columns

        Repeater {
            model: root.view.tiles
            delegate: PresetTile { view: root.view; tileW: grid.tileW }
        }
    }

    // A preset (filled) or a recent duration (outlined): click starts it
    component PresetTile: Rectangle {
        id: tile
        property var  view
        property real tileW
        required property var modelData
        required property int index
        readonly property var  steps: modelData.steps
        readonly property bool on:    tile.view.hot === index
        readonly property real total: steps.reduce((a, b) => a + b, 0)

        implicitWidth:  tileW
        implicitHeight: Theme.btnH
        radius: Theme.radiusInner
        color:  on ? Colors.hoverPill : modelData.preset ? Theme.bgItemHover : "transparent"
        border.width: 1
        border.color: on ? Theme.accent
                    : tileMouse.containsMouse || !modelData.preset ? Theme.outline : "transparent"
        Behavior on color { ColorAnimation { duration: 120; easing.type: Easing.OutQuad } }

        Column {
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 12 }
            spacing: 2

            Row {
                width: parent.width
                spacing: 6
                Text {
                    visible: !tile.modelData.preset
                    anchors.verticalCenter: parent.verticalCenter
                    text:           "󰋚"
                    font.family:    Theme.iconFont
                    font.pixelSize: 13
                    color:          Theme.fgMuted
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    // Leaves room for the × on hover
                    width:          parent.width - (tile.modelData.preset ? 14 : 19)
                    elide:          Text.ElideRight
                    text:           tile.view.title(tile.modelData)
                    font.family:    Theme.textFont
                    font.pixelSize: 14
                    font.weight:    Font.DemiBold
                    color:          tile.on ? Theme.accent : Theme.fgMain
                }
            }
            Text {
                visible:        tile.modelData.name !== "" || tile.steps.length > 1
                width:          parent.width
                elide:          Text.ElideRight
                text: tile.steps.length > 1 ? tile.steps.length + " steps · " + Svc.Timers.fmt(tile.total)
                                            : tile.view.durLabel(tile.steps[0])
                font.family:    Theme.textFont
                font.pixelSize: 12
                color:          Theme.fgMuted
            }
            // A sequence's steps, each as long as its share; every second
            // one (the breaks of a work/break sequence) muted
            Row {
                visible:   tile.steps.length > 1
                width:     parent.width
                height:    7
                topPadding: 3
                spacing:   2
                Repeater {
                    model: tile.steps.length > 1 ? tile.steps : []
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width:   Math.max(2, (tile.width - 24 - 2 * (tile.steps.length - 1)) * modelData / tile.total)
                        height:  4
                        radius:  2
                        color:   index % 2 ? Theme.accentBlue : Theme.accent
                        opacity: index % 2 ? 0.5 : 0.8
                    }
                }
            }
        }

        MouseArea {
            id: tileMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape:  Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (m) => {
                if (m.button === Qt.RightButton) tile.view.removeTile(tile.index)
                else tile.view.startDraft(tile.modelData)
            }
        }

        // × on hover: removes the preset (above the tile's MouseArea)
        Rectangle {
            visible: tile.modelData.preset && (tileMouse.containsMouse || xMouse.containsMouse)
            anchors { right: parent.right; top: parent.top; margins: 5 }
            width: 20; height: 20
            radius: 10
            color:  xMouse.containsMouse ? Theme.bgItemHover : Theme.bgItem
            Text {
                anchors.centerIn: parent
                text:           "󰅖"
                font.family:    Theme.iconFont
                font.pixelSize: 12
                color:          Theme.fgMain
            }
            MouseArea {
                id: xMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked:    tile.view.removeTile(tile.index)
            }
        }
    }
}
