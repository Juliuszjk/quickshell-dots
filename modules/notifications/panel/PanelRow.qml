import QtQuick
import ".."
import "../../../theme.js" as Theme
import "../../../services" as Svc
import QtQuick.Shapes

// PanelRow — one popup inside NotificationPanel: icon in a countdown ring, app,
// summary and body; hovering pauses the countdown, shows the × and unfolds the
// actions. It drops in once the panel has grown past it and slides out to the
// right when it leaves.

Item {
    id: root

    required property int    uid
    required property int    notifId
    required property string app
    required property string summary
    required property string body
    required property int    urgency
    required property string image
    required property string actions
    required property bool   leaving
    required property int    leaveDelay

    property Item panel: null

    readonly property int  dismissNormal:   5000
    readonly property int  dismissCritical: 10000
    readonly property bool critical: urgency === 2
    readonly property var  parsedActions: {
        try { return JSON.parse(root.actions) } catch (e) { return [] }
    }
    readonly property color tint: critical ? Theme.accentRed : Theme.accent

    // ── SLOT ──────────────────────────────────────────────────────────────────
    readonly property var  slot: panel ? panel.slots[uid] ?? null : null
    readonly property bool inView: slot !== null && slot.idx < panel.maxShown
    property bool placed: false
    property real slotY:  0
    property real slotH:  66
    property int  idx:    0

    onSlotChanged: {
        if (!slot) return
        slotY  = slot.y
        slotH  = slot.h
        idx    = slot.idx
        placed = true
    }
    Behavior on slotY { enabled: root.placed; SpringAnimation { spring: 4.8; damping: 0.48; epsilon: 0.05 } }
    Behavior on slotH { enabled: root.placed; SpringAnimation { spring: 5.8; damping: 0.54; epsilon: 0.05 } }

    readonly property real collapsedH: Math.max(66, textCol.implicitHeight + 24)
    readonly property real expandedH:  collapsedH + (parsedActions.length > 0 ? 38 : 0)
    readonly property real wantH:      hover.hovered && !leaving ? expandedH : collapsedH
    onWantHChanged: if (panel) panel.setHeight(uid, wantH)
    Component.onCompleted: if (panel) panel.setHeight(uid, wantH)

    // ── LIFECYCLE ─────────────────────────────────────────────────────────────
    // Shown once the panel's surface has grown past the row's top
    property bool shown:   false
    property bool started: false
    property bool going:   false
    property bool done:    false

    readonly property bool roomFor: panel !== null && inView && panel.panelH > slotY + 26
    onRoomForChanged: if (roomFor && !leaving) shown = true

    property real a: going ? 0 : (shown && inView ? 1 : 0)
    Behavior on a { SpringAnimation { spring: root.going ? 6.7 : 3.8; damping: root.going ? 0.64 : 0.4; epsilon: 0.002 } }

    onAChanged: {
        if (!started && a > 0.9) started = true
        if (done || !going || a > 0.02) return
        done = true
        const p = panel, u = uid
        Qt.callLater(() => p.finish(u))
    }

    Timer {
        interval: root.leaveDelay
        running:  root.leaving && !root.going
        onTriggered: {
            root.going = true
            // Never shown (hidden past the fourth): nothing to animate
            if (root.a < 0.02) root.aChanged()
        }
    }

    // ── COUNTDOWN ─────────────────────────────────────────────────────────────
    property real progress: 1
    NumberAnimation {
        id: countdown
        target:   root
        property: "progress"
        from:     1
        to:       0
        duration: root.critical ? root.dismissCritical : root.dismissNormal
        running:  root.started && !root.leaving
        paused:   running && (hover.hovered || !root.inView || (root.panel && root.panel.suppressed))
        onFinished: Svc.NotificationService.dismissPopup(root.notifId)
    }
    onSummaryChanged: if (countdown.running) countdown.restart()
    onBodyChanged:    if (countdown.running) countdown.restart()

    // ── ROW ───────────────────────────────────────────────────────────────────
    x:       12 + (going ? (1 - a) * 70 : 0)
    y:       slotY + (going ? 0 : (1 - a) * -14)
    width:   panel ? panel.width - 24 : 0
    height:  slotH
    opacity: Math.max(0, Math.min(1, a))
    visible: opacity > 0.005

    HoverHandler { id: hover; enabled: !root.leaving }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusInner
        color:  hover.hovered ? Qt.alpha(Theme.fgMain, 0.06) : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    // Hairline between rows
    Rectangle {
        x:       12
        width:   parent.width - 24
        height:  1
        y:       -3   // half the panel's gap
        color:   Theme.outline
        opacity: root.idx > 0 && !hover.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }

    // Time left as a ring around the icon. Not Lib.CircularProgress: its eased
    // Behavior restarts on every frame of the countdown and never gets to move
    Item {
        x:      8
        y:      11
        width:  44
        height: 44

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor:   "transparent"
                strokeColor: root.progress > 0 ? Qt.alpha(root.tint, 0.6) : "transparent"
                strokeWidth: 2
                capStyle:    ShapePath.RoundCap
                PathAngleArc {
                    centerX: 22; centerY: 22
                    radiusX: 21; radiusY: 21
                    startAngle: -90
                    sweepAngle: 360 * root.progress
                }
            }
        }

        NotifIcon {
            anchors.centerIn: parent
            width:     36
            height:    36
            radius:    18
            glyphSize: 18
            app:       root.app
            image:     root.image
            critical:  root.critical
        }
    }

    Column {
        id: textCol
        x:       62
        y:       12
        width:   root.width - 62 - 34
        spacing: 3

        Row {
            spacing: 6
            Text {
                text:               root.app.toUpperCase()
                font.family:        Theme.textFont
                font.pixelSize:     10
                font.weight:        700
                font.letterSpacing: 0.6
                color:              root.tint
            }
            Text {
                text:           "now"
                font.family:    Theme.textFont
                font.pixelSize: 10
                color:          Qt.alpha(Theme.fgMain, 0.5)
            }
        }
        Text {
            width:            parent.width
            text:             root.summary
            textFormat:       Text.PlainText
            font.family:      Theme.textFont
            font.pixelSize:   13
            font.weight:      700
            color:            Theme.fgMain
            wrapMode:         Text.Wrap
            elide:            Text.ElideRight
            maximumLineCount: 2
        }
        Text {
            width:            parent.width
            visible:          root.body !== ""
            text:             root.body
            textFormat:       Text.PlainText
            font.family:      Theme.textFont
            font.pixelSize:   12
            color:            Qt.alpha(Theme.fgMain, 0.62)
            wrapMode:         Text.Wrap
            elide:            Text.ElideRight
            maximumLineCount: 2
        }
    }

    DismissButton {
        x:       root.width - width - 6
        y:       8
        opacity: hover.hovered ? 1 : 0.35
        Behavior on opacity { NumberAnimation { duration: 120 } }
        onClicked: Svc.NotificationService.dismissPopup(root.notifId)
    }

    Row {
        readonly property real open: Math.max(0, Math.min(1, (root.slotH - root.collapsedH) / 38))
        x:       62
        y:       textCol.y + textCol.height + 8
        spacing: 6
        opacity: open
        visible: open > 0.01

        Repeater {
            model: root.parsedActions
            delegate: ActionChip {
                required property var modelData
                text: modelData.label
                onClicked: {
                    Svc.NotificationService.invokeAction(root.notifId, modelData.id)
                    Svc.NotificationService.dismissPopup(root.notifId)
                }
            }
        }
    }
}
