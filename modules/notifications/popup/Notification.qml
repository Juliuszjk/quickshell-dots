import QtQuick
import ".."
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../../../utils"

// Notification — one popup in the pills style. It pops in from the screen edge
// as a pill around its icon, then unrolls leftwards into the card, and rolls
// back up into the pill before it slides out. It counts down while it's one of
// the shown cards and isn't hovered; hovering also unfolds its actions. The
// stack (Content) hands out the slot; all motion is springs.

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

    property Item stack: null

    readonly property int  dismissNormal:   5000
    readonly property int  dismissCritical: 10000
    readonly property bool critical: urgency === 2
    readonly property var  parsedActions: {
        try { return JSON.parse(root.actions) } catch (e) { return [] }
    }

    function clamp01(x) { return Math.max(0, Math.min(1, x)) }

    anchors.fill: parent
    z: slotZ

    // ── SLOT ──────────────────────────────────────────────────────────────────
    // Taken over from the stack while the card is live; a leaving card keeps its
    // last one. The first assignment jumps, later ones spring.
    readonly property var slot: stack ? stack.slots[uid] ?? null : null
    property bool placed: false
    property real slotY:  0
    property real slotH:  72
    property real dep:    0     // depth in the deck, 0 for a shown card
    property real fade:   1
    property int  slotZ:  100
    readonly property bool shownSlot: slot !== null && slot.idx < stack.maxShown

    onSlotChanged: {
        if (!slot) return
        slotY = slot.y
        slotH = slot.h
        dep   = slot.dep
        fade  = slot.dep <= 2 ? 1 : 0
        slotZ = 100 - slot.idx
        placed = true
    }
    Behavior on slotY { enabled: root.placed; SpringAnimation { spring: 4.5; damping: 0.45; epsilon: 0.05 } }
    Behavior on slotH { enabled: root.placed; SpringAnimation { spring: 5.8; damping: 0.54; epsilon: 0.05 } }
    Behavior on dep   { enabled: root.placed; SpringAnimation { spring: 4.8; damping: 0.48; epsilon: 0.002 } }
    Behavior on fade  { NumberAnimation { duration: 200; easing.type: Easing.OutQuad } }

    readonly property real collapsedH: Math.max(72, textCol.implicitHeight + 28)
    readonly property real expandedH:  collapsedH + (parsedActions.length > 0 ? 38 : 0)
    readonly property real wantH:      hover.hovered && !leaving ? expandedH : collapsedH
    onWantHChanged: if (stack) stack.setHeight(uid, wantH)

    // ── LIFECYCLE ─────────────────────────────────────────────────────────────
    // a: pop in / slide out; m: pill (0) → card (1). In: a first, m once a is
    // past halfway. Out (after the stagger delay): m first, a once m is low.
    property bool entered: false
    property bool mOn:     false
    property bool going:   false
    property bool done:    false

    property real a: !entered ? 0 : (going ? (m < 0.35 ? 0 : 1) : 1)
    property real m: going ? 0 : (mOn ? 1 : 0)
    Behavior on a { SpringAnimation { spring: 4.8; damping: root.going ? 0.48 : 0.3; epsilon: 0.002 } }
    Behavior on m { SpringAnimation { spring: root.going ? 6 : 3.8; damping: root.going ? 0.58 : 0.37; epsilon: 0.002 } }

    onAChanged: { if (!mOn && a > 0.55) mOn = true; checkDone() }
    onMChanged: checkDone()
    function checkDone() {
        if (done || !going || a > 0.02 || m > 0.1) return
        done = true
        const s = stack, u = uid
        Qt.callLater(() => s.finish(u))
    }

    Timer {
        interval: root.leaveDelay
        running:  root.leaving && !root.going
        onTriggered: root.going = true
    }

    Component.onCompleted: {
        if (stack) stack.setHeight(uid, wantH)
        holdClock(pulsing)
        entered = true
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
        running:  root.mOn && !root.leaving
        paused:   running && (hover.hovered || !root.shownSlot)
        onFinished: Svc.NotificationService.dismissPopup(root.notifId)
    }
    // A replaced notification starts over
    onSummaryChanged: if (countdown.running) countdown.restart()
    onBodyChanged:    if (countdown.running) countdown.restart()

    // ── CRITICAL PULSE (on the shared Motion clock) ───────────────────────────
    readonly property bool pulsing: critical && !going
    property real phase: 0
    readonly property real pulse: 0.5 + 0.5 * Math.sin(phase * 4)
    property bool _held: false
    function holdClock(on) {
        if (on === _held) return
        _held = on
        on ? Motion.acquire() : Motion.release()
    }
    onPulsingChanged: holdClock(pulsing)
    Component.onDestruction: holdClock(false)
    Connections {
        target:  Motion
        enabled: root.pulsing
        function onTick(dt) { root.phase += dt }
    }

    // ── CARD ──────────────────────────────────────────────────────────────────
    readonly property real mm:    clamp01(m)
    readonly property real fullW: (stack ? stack.cardW : 340) - 24 * dep
    readonly property real cardW: 52 + (fullW - 52) * Math.max(0, Math.min(m, 1.06))
    readonly property real cardH: 52 + (slotH - 52) * mm
    readonly property real textO: clamp01((m - 0.6) / 0.4) * clamp01(1 - dep)
    readonly property real actO:  textO * clamp01((slotH - collapsedH) / 38)
    readonly property color tint: critical ? Theme.accentRed : Theme.accent

    Item {
        id: body
        x:       root.width - (root.stack ? root.stack.edgeGap : 10) - width + (1 - Math.min(1, root.a)) * 130 - 12 * root.dep
        y:       root.slotY + (root.slotH - height) / 2
        width:   root.cardW
        height:  root.cardH
        scale:   0.6 + 0.4 * root.a
        transformOrigin: Item.Right
        opacity: root.clamp01(root.a * 1.6) * root.fade
        visible: opacity > 0.005

        // Soft ring around a critical card
        Rectangle {
            readonly property real g: 2 + 4 * root.pulse
            visible:      root.critical
            anchors { fill: parent; margins: -g }
            radius:       card.radius + g
            color:        "transparent"
            border.width: g
            border.color: Qt.alpha(Theme.accentRed, 0.1 + 0.12 * root.pulse)
        }

        Rectangle {
            id: card
            anchors.fill: parent
            radius:       26 - 4 * root.mm
            color:        Theme.bgCard
            border.width: 1
            border.color: root.critical ? Qt.alpha(Theme.accentRed, 0.55) : Qt.alpha(Theme.fgMain, 0.08)
            clip:         true

            HoverHandler { id: hover; enabled: !root.leaving }

            NotifIcon {
                x:        1 + 11 * root.mm
                y:        1 + 13 * root.mm
                width:    50 - 8 * root.mm
                height:   width
                radius:   25 - 11 * root.mm
                app:      root.app
                image:    root.image
                critical: root.critical
            }

            Column {
                id: textCol
                x:       66
                y:       14
                width:   (root.stack ? root.stack.cardW : 340) - 106
                spacing: 3
                opacity: root.textO
                transform: Translate { x: (1 - root.textO) * 10 }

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
                x:       card.width - width - 10
                y:       10
                opacity: root.textO
                visible: opacity > 0.01
                onClicked: Svc.NotificationService.dismissPopup(root.notifId)
            }

            Row {
                x:       66
                y:       textCol.y + textCol.height + 10
                spacing: 6
                opacity: root.actO
                visible: opacity > 0.01
                transform: Translate { y: (1 - root.actO) * -6 }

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

            // Time left, inset so it stays clear of the rounded corners
            Rectangle {
                x:       card.radius
                y:       card.height - 6
                height:  2
                radius:  1
                width:   (card.width - 2 * card.radius) * root.progress
                color:   root.tint
                opacity: root.textO * 0.7
            }
        }
    }
}
