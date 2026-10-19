import QtQuick
import QtQuick.Layouts
import "../../theme.js" as Theme

// Card — reusable frosted-glass panel with hover lift effect.
// Children are placed inside a ColumnLayout via the default `content` alias.
// Set interactive: false to disable hover scaling (e.g. for static info cards).

Rectangle {
    id: root

    property int  pad:         Theme.padCard   // inner content padding
    property bool interactive: true            // enable hover scale + border highlight

    readonly property color cBg:           Qt.alpha(Theme.bgCard, 0.82)
    readonly property color cBorder:       Theme.outline
    readonly property color cBorderHover:  Theme.outlineHover
    readonly property color cShadow:       "black"


    // ── SETUP ─────────────────────────────────────────────────────────────────
    implicitHeight: container.implicitHeight + pad * 2
    implicitWidth:  container.implicitWidth  + pad * 2

    color:        root.cBg
    radius:       Theme.radiusOuter
    border.width: 1
    border.color: hoverHandler.hovered ? root.cBorderHover : root.cBorder

    scale: hoverHandler.hovered ? 1.005 : 1.0
    Behavior on scale        { NumberAnimation { duration: 300;  easing.type: Easing.OutQuint } }
    Behavior on border.color { ColorAnimation  { duration: 200 } }

    HoverHandler { id: hoverHandler; enabled: root.interactive }

    // ── LAYOUT ────────────────────────────────────────────────────────────────
    // Simulated drop shadow — slightly lower z, offset down
    Rectangle {
        z:              -1
        anchors.fill:   parent
        anchors.topMargin: 2
        color:          root.cShadow
        opacity:        0.12
        radius:         parent.radius
    }

    ColumnLayout {
        id:             container
        anchors.top:    parent.top
        anchors.left:   parent.left
        anchors.right:  parent.right
        anchors.margins:root.pad
        spacing:        0
    }

    default property alias content: container.data
}
