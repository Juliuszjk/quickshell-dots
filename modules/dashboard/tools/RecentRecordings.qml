import QtQuick
import Qt.labs.folderlistmodel
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import "../../../theme.js" as Theme
import "../../../services" as Svc

// RecentRecordings — the newest screen recordings, a row each: thumbnail
// (made once with ffmpegthumbnailer into ~/.cache/quickshell/rec-thumbs), name,
// size and date, Play / Cut (mpv) / Copy / Delete (to the trash). Copy puts the
// file on the clipboard as a URI list, which file managers, browsers and chat
// apps paste as the file itself.

ListView {
    id: root

    readonly property string thumbDir: Quickshell.env("HOME") + "/.cache/quickshell/rec-thumbs"

    clip: true
    spacing: 4
    boundsBehavior: Flickable.StopAtBounds

    model: FolderListModel {
        folder:      "file://" + Svc.ScreenRecorder.folder
        nameFilters: ["*.mp4", "*.mkv"]
        showDirs:    false
        sortField:   FolderListModel.Time
    }

    function run(cmd) { Quickshell.execDetached(["env", "-u", "MALLOC_CONF"].concat(cmd)) }  // see AppEngine.launch

    delegate: Rectangle {
        id: row
        required property string filePath
        required property string fileBaseName
        required property string fileName
        required property real   fileSize
        required property date   fileModified
        readonly property string thumb: root.thumbDir + "/" + fileBaseName + ".png"

        width: root.width
        height: 70
        radius: 16
        color: rowHover.hovered ? Theme.subtleFill : "transparent"
        HoverHandler { id: rowHover }

        Item {
            id: thumbBox
            x: 8; y: 8
            width: 96; height: 54

            Rectangle { id: mask; anchors.fill: parent; radius: 10; visible: false }
            Rectangle { anchors.fill: parent; radius: 10; color: Theme.bgItem }
            Image {
                id: img
                anchors.fill: parent
                cache: false
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                layer.enabled: true
                layer.effect: OpacityMask { maskSource: mask }
            }
            Text { anchors.centerIn: parent; text: "󰐊"; font.family: Theme.iconFont; font.pixelSize: 18; color: "white"; style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.5) }

            // Makes the thumbnail only if it's missing, then shows it
            Process {
                running: true
                command: ["bash", "-c", "[ -f \"$3\" ] || { mkdir -p \"$1\" && ffmpegthumbnailer -i \"$2\" -o \"$3\" -s 320 -t 10%; }", "thumb",
                          root.thumbDir, row.filePath, row.thumb]
                onExited: img.source = "file://" + row.thumb
            }
        }

        Column {
            anchors { left: thumbBox.right; leftMargin: 14; right: buttons.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            spacing: 3
            Text {
                width: parent.width
                text: row.fileName
                elide: Text.ElideMiddle
                font.family: Theme.textFont; font.pixelSize: 13; font.weight: 700
                color: Theme.fgMain
            }
            Text {
                text: (row.fileSize / 1048576).toFixed(row.fileSize < 10485760 ? 1 : 0) + " MB · "
                      + Qt.formatDateTime(row.fileModified, "ddd dd.MM hh:mm")
                font.family: Theme.textFont; font.pixelSize: 12
                color: Theme.fgMuted
            }
        }

        Row {
            id: buttons
            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            spacing: 2
            Repeater {
                model: [
                    { icon: "󰐊", cmd: ["mpv", row.filePath] },
                    { icon: "󰆐",  cmd: ["mpv", "--script-opts=cut-edit=yes", row.filePath] },
                    { icon: "󰆏", cmd: ["wl-copy", "--type", "text/uri-list", "file://" + row.filePath.split("/").map(encodeURIComponent).join("/")] },
                    { icon: "󰧧",  cmd: ["bash", "-c", "gio trash \"$1\" && rm -f \"$2\"", "trash", row.filePath, row.thumb] }
                ]
                delegate: Rectangle {
                    required property var modelData
                    width: 32; height: 32; radius: 16
                    color: btn.containsMouse ? Theme.subtleFillHover : "transparent"
                    Text { anchors.centerIn: parent; text: modelData.icon; font.family: Theme.iconFont; font.pixelSize: 15; color: modelData.icon === "󰧧" ? Theme.accentRed : Theme.fgMuted }
                    MouseArea { id: btn; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.run(modelData.cmd) }
                }
            }
        }
    }
}
