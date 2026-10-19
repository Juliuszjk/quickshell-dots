import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../../../theme.js" as Theme

// Shared bar dropdown shell — anchors to a bar pill and draws the connected shape.
PopupWindow {
    id: root

    property Item anchorItem: null
    property var triggerItem: null
    property int minMenuW: 280
    property bool canClose: true
    property color menuBgColor: Theme.bgPanel

    readonly property bool open: triggerItem !== null
    default property alias content: menuColumn.data

    readonly property bool isVisible: anchorItem !== null && (open || bgCanvas.targetH > 0)
    readonly property alias menuHover: menuHover

    signal requestClose()

    color: "transparent"

    Timer {
        id: closeTimer
        interval: 350
        onTriggered: {
            if (!menuHover.hovered && root.canClose)
                root.requestClose()
        }
    }

    function scheduleClose() {
        if (!menuHover.hovered && root.canClose)
            closeTimer.restart()
    }

    function cancelClose() {
        closeTimer.stop()
    }

    onTriggerItemChanged: {
        if (triggerItem)
            cancelClose()
        else
            scheduleClose()
    }

    visible: isVisible

    property real updateTrigger: anchorItem ? anchorItem.x + anchorItem.width + anchorItem.y : 0
    onUpdateTriggerChanged: if (visible) anchor.updateAnchor()

    anchor {
        item: root.anchorItem
        edges: Edges.Bottom | Edges.Left
        gravity: Edges.Bottom | Edges.Right
    }

    property real trayW: anchorItem ? Math.max(1, anchorItem.width) : 100
    property bool isCompact: trayW < (minMenuW - 15)
    property real contentW: menuColumn.implicitWidth + 16
    property real menuW: isCompact ? Math.max(minMenuW, contentW) : Math.max(trayW, contentW)
    property real radiusValue: Theme.radiusInner

    implicitWidth: Math.max(1, menuW)
    implicitHeight: Math.max(1, bgCanvas.targetH)

Canvas {
        id: bgCanvas
        anchors.fill: parent

        opacity: root.open ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

        property real targetH: root.open ? menuColumn.implicitHeight + (root.isCompact ? root.radiusValue + 12 : 16) : 0
        Behavior on targetH { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

        onTargetHChanged: requestPaint()
        onWidthChanged: requestPaint()

        HoverHandler {
            id: menuHover
            enabled: root.open
            onHoveredChanged: {
                if (hovered)
                    root.cancelClose()
                else
                    root.scheduleClose()
            }
        }

        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()

            if (targetH <= 2) return

            var r = root.radiusValue
            var h = targetH
            var w = root.menuW
            var trayW = root.trayW

            var bR = Math.max(0, Math.min(r, h - (root.isCompact ? r * 2 : 0)))

            ctx.fillStyle = root.menuBgColor
            ctx.strokeStyle = Theme.border
            ctx.lineWidth = 1

            ctx.beginPath()
            ctx.moveTo(0, 0)

            if (root.isCompact) {
                ctx.lineTo(trayW, 0)
                ctx.arc(trayW + r, 0, r, Math.PI, Math.PI / 2, true)
                ctx.lineTo(w - r, r)
                ctx.arc(w - r, r * 2, r, -Math.PI / 2, 0, false)
                ctx.lineTo(w, Math.max(r * 2, h - bR))
            } else {
                ctx.lineTo(w, 0)
                ctx.lineTo(w, Math.max(0, h - bR))
            }

            if (bR > 0) {
                ctx.arc(w - bR, h - bR, bR, 0, Math.PI / 2, false)
                ctx.lineTo(bR, h)
                ctx.arc(bR, h - bR, bR, Math.PI / 2, Math.PI, false)
            } else {
                ctx.lineTo(w, Math.max(0, h))
                ctx.lineTo(0, Math.max(0, h))
            }

            ctx.lineTo(0, 0)
            ctx.fill()

            ctx.beginPath()
            ctx.moveTo(trayW, 0)

            if (root.isCompact) {
                ctx.arc(trayW + r, 0, r, Math.PI, Math.PI / 2, true)
                ctx.lineTo(w - r, r)
                ctx.arc(w - r, r * 2, r, -Math.PI / 2, 0, false)
                ctx.lineTo(w, Math.max(r * 2, h - bR))
            } else {
                ctx.lineTo(w, Math.max(0, h - bR))
            }

            if (bR > 0) {
                ctx.arc(w - bR, h - bR, bR, 0, Math.PI / 2, false)
                ctx.lineTo(bR, h)
                ctx.arc(bR, h - bR, bR, Math.PI / 2, Math.PI, false)
            } else {
                ctx.lineTo(w, Math.max(0, h))
                ctx.lineTo(0, Math.max(0, h))
            }

            ctx.lineTo(0, 0)
            ctx.stroke()
        }

        ColumnLayout {
            id: menuColumn
            y: root.isCompact ? root.radiusValue + 4 : 8
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 8
            spacing: 4
            opacity: root.open ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }
    }
}
