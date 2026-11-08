import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../../theme.js" as Theme
import "../components/GooShape.js" as Goo

// TraySubMenu — one nested tray submenu, drawn in the bar's own surface like the
// dropdowns: its body flows sideways out of the parent menu's side at the row
// that opened it (a drop on a neck, then a spread, see GooShape), and BarGoo
// fuses it with the parent. It opens to the right, or, where the screen ends,
// to the left of the whole chain (so it never covers a menu before it, whose
// content would show through). Deeper submenus are created on demand, each
// hanging from the one before; the TrayMenu keeps the whole chain open while
// any of it is hovered.

Item {
    id: root

    property var  menuHandle: null
    property Item anchorItem: null   // the row that opened it
    property bool isOpen:     false
    property var  parentMenu: null   // the TrayMenu: close timer, overlay
    property var  parentBody: null   // the menu this one hangs from (TrayMenu or TraySubMenu)

    readonly property bool fromBar:   false   // BarGoo: hangs from a menu, not from the bar
    readonly property Item overlay:   parentMenu ? parentMenu.overlay : null
    readonly property bool open:      isOpen && anchorItem !== null && menuHandle !== null
    readonly property bool isVisible: open || gooP > 0.001

    // The chain from here down: hovered, and the input area it needs. An open
    // body takes its whole rect at once, so the pointer following it while it
    // spreads stays inside (and the mask holds still); a closing one takes
    // none, as its rows are going
    readonly property bool chainHovered: subHover.hovered || (child !== null && child.chainHovered)
    readonly property rect chainRect: {
        const a = open ? target : Qt.rect(0, 0, 0, 0)
        const b = child !== null && child.isVisible ? child.chainRect : Qt.rect(0, 0, 0, 0)
        if (b.width <= 0) return a
        if (a.width <= 0) return b
        const x0 = Math.min(a.x, b.x), y0 = Math.min(a.y, b.y)
        return Qt.rect(x0, y0, Math.max(a.x + a.width, b.x + b.width) - x0, Math.max(a.y + a.height, b.y + b.height) - y0)
    }
    readonly property alias chainHit: chainHit

    parent:       overlay
    anchors.fill: parent
    visible:      isVisible

    onOpenChanged: {
        if (open) updateGeometry()
        else if (child) child.isOpen = false
        gooTo(open ? 1 : 0)
    }
    onMenuHandleChanged: if (child) child.isOpen = false
    onAnchorItemChanged: updateGeometry()

    QsMenuOpener {
        id: menuOpener
        menu: root.menuHandle
    }

    // ── NESTED ────────────────────────────────────────────────────────────────
    // Created on first use straight into the overlay, where BarGoo finds it
    property var child: null
    function openChild(row, entry) {
        if (!child)
            child = Qt.createComponent("TraySubMenu.qml")
                      .createObject(root.overlay, { parentMenu: root.parentMenu, parentBody: root })
        if (!child) return
        child.anchorItem = row
        child.menuHandle = entry
        child.isOpen     = true
    }
    Component.onDestruction: if (child) child.destroy()

    // ── GEOMETRY ──────────────────────────────────────────────────────────────
    readonly property real margin:  12
    readonly property real cornerR: Theme.radiusInner
    readonly property real dropR:   14
    readonly property real menuW:   Math.max(200, menuColumn.implicitWidth + 16)
    readonly property real fullH:   Math.max(40, menuColumn.implicitHeight + 16)

    // The opening row, in our (the window's) coordinates
    property rect row: Qt.rect(0, 0, 0, 0)
    function updateGeometry() {
        if (!root.anchorItem || !root.parent) return
        const p = root.anchorItem.mapToItem(root, 0, 0)
        root.row = Qt.rect(p.x, p.y, root.anchorItem.width, root.anchorItem.height)
    }
    Timer {
        interval: 250
        repeat:   true
        running:  root.isVisible
        onTriggered: root.updateGeometry()
    }

    readonly property rect parentRect: parentBody ? parentBody.target : Qt.rect(0, 0, 0, 0)
    readonly property real parentLeft: parentBody ? (parentBody.leftmost ?? parentRect.x) : 0
    readonly property bool goLeft: (parentBody?.goLeft ?? false) || parentRect.x + parentRect.width + menuW > width - margin
    readonly property real bodyX: goLeft ? Math.max(margin, parentLeft - menuW) : parentRect.x + parentRect.width
    readonly property real leftmost: Math.min(bodyX, parentLeft)
    // Level with the row, kept on screen; it slides when another row takes it over
    property real bodyY: Math.max(margin, Math.min(row.y - 8, height - margin - fullH))
    Behavior on bodyY { enabled: root.gooP > 0.999; NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

    readonly property rect target: Qt.rect(bodyX, bodyY, menuW, fullH)

    // ── GOO ───────────────────────────────────────────────────────────────────
    // As the dropdowns, a little quicker (a smaller body): open 440 ms, close
    // 500 ms, a reversal mid-way takes the remaining share
    property real gooP: 0
    NumberAnimation { id: gooAnim; target: root; property: "gooP" }
    function gooTo(v) {
        gooAnim.stop()
        const dist = Math.abs(v - root.gooP)
        if (dist < 0.001) { root.gooP = v; return }
        const opening = v > root.gooP
        gooAnim.to          = v
        gooAnim.duration    = (opening ? 440 : 500) * dist
        gooAnim.easing.type = opening ? Easing.Linear : Easing.InOutCubic
        gooAnim.start()
    }

    // Where it meets the body it flows out of
    readonly property real originX: goLeft ? bodyX + menuW : bodyX
    readonly property real originY: row.y + row.height / 2
    readonly property var  goo:      Goo.shape(gooP, originX, originY, goLeft ? -1 : 1, 0, dropR, target, cornerR)
    readonly property var  gooReach: Goo.reach(originX, originY, dropR, target)

    // Input area of the chain; the TrayMenu hands it to the Bar's mask
    Item {
        id: chainHit
        x:      root.chainRect.x
        y:      root.chainRect.y
        width:  root.chainRect.width
        height: root.chainRect.height
    }

    // ── BODY ──────────────────────────────────────────────────────────────────
    Item {
        id: subHit
        x:      root.bodyX
        y:      root.bodyY
        width:  root.menuW
        height: root.fullH
        clip:   true

        HoverHandler {
            id: subHover
            enabled: root.open
            onHoveredChanged: {
                if (!root.parentMenu) return
                if (hovered) root.parentMenu.cancelClose()
                else root.parentMenu.scheduleClose()
            }
        }

        ColumnLayout {
            id: menuColumn
            x:       8
            y:       8
            width:   parent.width - 16
            spacing: 4
            enabled: root.open   // closing: no more clicks while it fades out
            opacity: root.open && root.gooP >= 0.55 ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

            Repeater {
                model: menuOpener.children

                Rectangle {
                    id: childMenuItemRect
                    property var entry: modelData

                    readonly property bool isSep: entry ? entry.isSeparator : false
                    readonly property bool hasChil: entry ? entry.hasChildren : false
                    readonly property bool isEnab: entry ? entry.enabled : false
                    readonly property string eIcon: (entry && entry.icon) ? entry.icon : ""
                    readonly property string eText: (entry && entry.text) ? entry.text : ""

                    Layout.fillWidth: true
                    Layout.preferredHeight: isSep ? 1 : 32
                    Layout.minimumWidth: 180
                    implicitWidth: isSep ? 0 : childRow.implicitWidth + 12
                    color: itemMouse.containsMouse && !isSep ? Theme.bgItemHover : "transparent"
                    radius: 6
                    visible: entry !== null

                    Rectangle {
                        visible: parent.isSep
                        anchors.centerIn: parent
                        width: parent.width - 16
                        height: 1
                        color: Theme.border
                    }

                    RowLayout {
                        id: childRow
                        anchors.fill: parent
                        anchors.margins: 6
                        visible: !parent.isSep
                        spacing: 8

                        Image {
                            source: childMenuItemRect.eIcon
                            Layout.preferredWidth: 16
                            Layout.preferredHeight: 16
                            sourceSize: Qt.size(32, 32)
                            visible: childMenuItemRect.eIcon !== ""
                        }

                        Text {
                            text: childMenuItemRect.eText
                            color: childMenuItemRect.isEnab ? Theme.fgMain : Theme.fgMuted
                            font.family: Theme.textFont
                            font.pixelSize: 13
                            Layout.fillWidth: true
                            Layout.maximumWidth: 360
                            elide: Text.ElideRight
                        }

                        Text {
                            text: childMenuItemRect.hasChil ? "▶" : ""
                            color: Theme.fgMuted
                            font.family: Theme.textFont
                            font.pixelSize: 10
                            visible: childMenuItemRect.hasChil
                        }
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: parent.isEnab && !parent.isSep

                        onClicked: {
                            if (childMenuItemRect.entry && !childMenuItemRect.hasChil) {
                                childMenuItemRect.entry.triggered()
                                root.isOpen = false
                                if (root.parentMenu) root.parentMenu.targetItem = null
                            }
                        }

                        onEntered: {
                            if (root.parentMenu) root.parentMenu.cancelClose()
                            if (childMenuItemRect.hasChil) root.openChild(childMenuItemRect, childMenuItemRect.entry)
                            else if (root.child) root.child.isOpen = false
                        }
                    }
                }
            }
        }
    }
}
