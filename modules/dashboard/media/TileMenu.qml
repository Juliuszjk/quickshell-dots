import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme
import "../../../utils"

// TileMenu — the Media tab home's right-click menu for a playlist: Play, Open,
// then Hide (or Show again for a hidden one; Liked Songs can't be hidden).
// Drawn inside the tab, so the owner places it with `popup(entry, x, y)` (kept
// inside `bounds`) and closes it on any click outside; emits
// picked(action, entry) with "play" | "open" | "hide" | "unhide".

Rectangle {
    id: root

    property Item bounds: parent
    property var  entry:  null   // kept while it fades out, so the rows don't collapse
    property bool shown:  false

    signal picked(string action, var entry)

    readonly property var items: !root.entry ? [] : [
        { a: "play",    i: "󰐊", l: "Play" },
        { a: "open",    i: "󰲸", l: "Open" }
    ].concat(root.entry.id === "liked" ? []
           : root.entry.hidden ? [{ a: "-" }, { a: "unhide", i: "󰈈", l: "Show again" }]
           : [{ a: "-" }, { a: "hide", i: "󰈉", l: "Hide", k: "moves to Hidden" }])

    function popup(e, x, y) {
        root.entry = e
        root.shown = true
        root.x = Math.max(0, Math.min(x, root.bounds.width - root.width))
        root.y = y + root.implicitHeight > root.bounds.height ? Math.max(0, y - root.implicitHeight) : y
    }
    function close() { root.shown = false }

    width:          196
    // From the rows, so popup() can place it before the layout has run
    implicitHeight: 12 + root.items.reduce((h, it) => h + (it.a === "-" ? 9 : 36), 0)
    height:         implicitHeight
    radius:         Theme.radiusInner
    color:          Colors.bg
    border.width:   1
    border.color:   Theme.border
    z:              10

    opacity: root.shown ? 1 : 0
    scale:   root.shown ? 1 : 0.95
    visible: opacity > 0
    transformOrigin: Item.TopLeft
    Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
    Behavior on scale   { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

    ColumnLayout {
        id: list
        anchors { fill: parent; margins: 6 }
        spacing: 0

        Repeater {
            model: root.items

            delegate: Item {
                id: item
                required property var modelData
                readonly property bool sep: modelData.a === "-"

                Layout.fillWidth:       true
                Layout.preferredHeight: item.sep ? 9 : 36

                Rectangle {
                    visible: item.sep
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter
                              leftMargin: 6; rightMargin: 6 }
                    height: 1
                    color:  Theme.outline
                }

                Rectangle {
                    visible: !item.sep
                    anchors.fill: parent
                    radius: Theme.radiusInner - 6
                    color:  rowMouse.containsMouse ? Colors.hoverPill : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }

                    RowLayout {
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        spacing: 10

                        Text {
                            Layout.preferredWidth: 18
                            horizontalAlignment:   Text.AlignHCenter
                            text:           item.modelData.i ?? ""
                            font.family:    Theme.iconFont
                            font.pixelSize: 16
                            color:          rowMouse.containsMouse ? Theme.accent : Theme.fgMuted
                        }
                        Text {
                            Layout.fillWidth: true
                            text:           item.modelData.l ?? ""
                            font.family:    Theme.textFont
                            font.pixelSize: 13
                            color:          Theme.fgMain
                        }
                        Text {
                            visible:        !!item.modelData.k
                            text:           item.modelData.k ?? ""
                            font.family:    Theme.textFont
                            font.pixelSize: 11
                            color:          Theme.fgMuted
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape:  Qt.PointingHandCursor
                        onClicked: {
                            root.close()
                            root.picked(item.modelData.a, root.entry)
                        }
                    }
                }
            }
        }
    }
}
