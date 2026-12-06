import QtQuick
import Qt.labs.folderlistmodel
import Qt5Compat.GraphicalEffects
import Quickshell
import "../../../theme.js" as Theme
import "../../../utils"

// RecentShots — the newest screenshots as a scrolling grid; hovering one shows
// Copy / Edit (Satty) / Delete (to the trash), a click opens it.

GridView {
    id: root

    readonly property string folderPath: Quickshell.env("HOME") + "/Pictures/Screenshots"

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    cellWidth:  width / 4
    cellHeight: cellWidth * 0.625 + 10

    model: FolderListModel {
        folder:      "file://" + root.folderPath
        nameFilters: ["*.png", "*.jpg"]
        showDirs:    false
        sortField:   FolderListModel.Time
    }

    function run(cmd) { Quickshell.execDetached(["env", "-u", "MALLOC_CONF"].concat(cmd)) }  // see AppEngine.launch

    delegate: Item {
        id: cell
        required property string filePath
        required property date   fileModified
        width:  root.cellWidth
        height: root.cellHeight

        Item {
            id: frame
            anchors { fill: parent; rightMargin: 10; bottomMargin: 10 }

            Rectangle { id: mask; anchors.fill: parent; radius: 14; visible: false }
            Rectangle { anchors.fill: parent; radius: 14; color: Theme.subtleFill }
            Image {
                anchors.fill: parent
                source:       "file://" + cell.filePath
                sourceSize:   Qt.size(320, 200)
                fillMode:     Image.PreserveAspectCrop
                asynchronous: true
                layer.enabled: true
                layer.effect: OpacityMask { maskSource: mask }
            }

            Rectangle {
                anchors.fill: parent
                radius: 14
                color: Qt.rgba(0, 0, 0, 0.5)
                opacity: hover.hovered ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 140 } }

                Row {
                    anchors.centerIn: parent
                    spacing: 4
                    Repeater {
                        model: [
                            { icon: "󰆏", cmd: ["bash", "-c", "wl-copy --type image/png < \"$1\"", "copy", cell.filePath] },
                            { icon: "󰏫", cmd: ["satty", "--filename", cell.filePath, "--output-filename", cell.filePath] },
                            { icon: "󰧧",  cmd: ["gio", "trash", cell.filePath] }
                        ]
                        delegate: Rectangle {
                            required property var modelData
                            width: 30; height: 30; radius: 15
                            color: btn.containsMouse ? Theme.bgItemHover : Colors.bg
                            Text { anchors.centerIn: parent; text: modelData.icon; font.family: Theme.iconFont; font.pixelSize: 14; color: modelData.icon === "󰧧" ? Theme.accentRed : Theme.fgMain }
                            MouseArea { id: btn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.run(modelData.cmd) }
                        }
                    }
                }
            }

            Text {
                anchors { left: parent.left; bottom: parent.bottom; margins: 8 }
                text: Qt.formatDateTime(cell.fileModified, "dd.MM hh:mm")
                font.family: Theme.textFont; font.pixelSize: 10; font.weight: 700
                color: "white"
                style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.5)
            }

            HoverHandler { id: hover }
            TapHandler { onTapped: root.run(["xdg-open", cell.filePath]) }
        }
    }
}
