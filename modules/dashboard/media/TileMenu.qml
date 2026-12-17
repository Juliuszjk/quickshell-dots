import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme
import "../../../utils"

// TileMenu — the Media tab's small menus: by default the home's right-click
// menu for a playlist (Play, Open, then Hide, or Show again for a hidden one;
// Liked Songs and played albums / artists can't be hidden); `actions` replaces those rows (a track's menu,
// the device list). Drawn inside the tab, so the owner places it with
// `popup(entry, x, y)` (kept inside `bounds`, re-placed when its rows change)
// and closes it on any click outside; emits picked(action, entry, row) with
// the row's `a` ("play" | "open" | "hide" | "unhide" for playlists).

Rectangle {
    id: root

    property Item bounds: parent
    property var  entry:  null   // kept while it fades out, so the rows don't collapse
    property bool shown:  false
    // Rows instead of the playlist ones: { a, i, l, k?, on? }; "-" = separator,
    // an empty `a` = a muted row that can't be picked, `on` = accent (current)
    property var  actions: null

    signal picked(string action, var entry, var row)

    readonly property var items: root.actions ? root.actions : !root.entry ? [] : [
        { a: "play",    i: "󰐊", l: "Play" },
        { a: "open",    i: "󰲸", l: "Open" }
    ].concat(root.entry.id === "liked" || root.entry.kind ? []
           : root.entry.hidden ? [{ a: "-" }, { a: "unhide", i: "󰈈", l: "Show again" }]
           : [{ a: "-" }, { a: "hide", i: "󰈉", l: "Hide", k: "moves to Hidden" }])

    property point _at
    function popup(e, x, y) {
        root.entry = e
        root.shown = true
        root._at = Qt.point(x, y)
        root.place()
    }
    function place() {
        const x = root._at.x, y = root._at.y
        root.x = Math.max(0, Math.min(x, root.bounds.width - root.width))
        root.y = y + root.implicitHeight > root.bounds.height ? Math.max(0, y - root.implicitHeight) : y
    }
    onImplicitHeightChanged: if (root.shown) root.place()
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
                readonly property bool isOn: !!modelData.on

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
                    color:  rowMouse.containsMouse && item.modelData.a ? Colors.hoverPill : "transparent"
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
                            color:          item.isOn || rowMouse.containsMouse && item.modelData.a ? Theme.accent : Theme.fgMuted
                        }
                        Text {
                            Layout.fillWidth: true
                            text:           item.modelData.l ?? ""
                            elide:          Text.ElideRight
                            font.family:    Theme.textFont
                            font.pixelSize: 13
                            color:          item.isOn ? Theme.accent : item.modelData.a ? Theme.fgMain : Theme.fgMuted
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
                        cursorShape:  item.modelData.a ? Qt.PointingHandCursor : Qt.ArrowCursor
                        // A muted row keeps the click, so the menu stays open
                        onClicked: {
                            if (!item.modelData.a) return
                            root.close()
                            root.picked(item.modelData.a, root.entry, item.modelData)
                        }
                    }
                }
            }
        }
    }
}
