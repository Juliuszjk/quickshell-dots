import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import ".."
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../../../components/effects"

// Clock — date and time; a click opens the bar style menu (BarStyleMenu). On
// hover the date rolls up and the next calendar event takes its place; the pill
// widens to fit it (the rest of the right side slides left) and shrinks back
// once the pointer has left both the clock and its menu.
Item {
    id: clockContainer
    readonly property string dateFmt: "ddd, MMM d"
    readonly property string timeFmt: "hh:mm"
    property Item overlay: null   // Bar's menu layer, where the dropdown is drawn
    property bool menuOpen: false

    BarStyleMenu {
        id: styleMenu
        overlay:     clockContainer.overlay
        anchorItem:  clockContainer
        triggerItem: clockContainer.menuOpen ? clockContainer : null
        onRequestClose: clockContainer.menuOpen = false
    }

    height: 34
    width:  clockRow.implicitWidth + 30

    // While the dropdown is shown it owns the pill's shape, so the pill stays put
    readonly property bool hoverFx: clockArea.containsMouse && !styleMenu.isVisible

    // ── NEXT EVENT ────────────────────────────────────────────────────────────
    // "25 min · …" within the hour, else the time, "Tmrw 08:00" or "Mon 09:00"
    property string nextEvent: ""
    function updateNext() {
        const now = new Date()
        let best = null, bestT = 0
        for (const e of Svc.CalendarService.events) {
            if (e.allDay || !e.startTime) continue
            const t = new Date(e.startDate + "T" + e.startTime + ":00").getTime()
            if (t > now.getTime() && (!best || t < bestT)) { best = e; bestT = t }
        }
        if (!best) { nextEvent = "No events"; return }
        const d = new Date(bestT), mins = Math.round((bestT - now.getTime()) / 60000)
        const tmrw = new Date(now); tmrw.setDate(now.getDate() + 1)
        let when
        if (mins < 60)                                    when = mins + " min"
        else if (d.toDateString() === now.toDateString()) when = Qt.formatTime(d, "hh:mm")
        else if (d.toDateString() === tmrw.toDateString()) when = "Tmrw " + Qt.formatTime(d, "hh:mm")
        else                                              when = Qt.formatDateTime(d, "ddd hh:mm")
        nextEvent = when + " · " + best.title
    }
    Connections {
        target: Svc.CalendarService
        function onEventsChanged() { if (clockArea.containsMouse) clockContainer.updateNext() }
    }
    // Stays out while the style menu is open, so a click doesn't make it jump
    readonly property bool peek: (clockArea.containsMouse || styleMenu.isVisible) && nextEvent !== ""

    scale: clockArea.pressed ? 0.98 : (clockContainer.hoverFx ? 1.02 : 1.0)
    y:     clockArea.pressed ? 1 : 0
    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack;  easing.overshoot: 1.05 } }
    Behavior on y     { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    Rectangle { id: clockMask; anchors.fill: parent; radius: 17; visible: false; antialiasing: true }

    // Masked only while the shimmer sweeps; the rectangles round themselves
    Item {
        anchors.fill: parent
        layer.enabled: clockShimmer.running
        layer.effect: OpacityMask { maskSource: clockMask }

        // While the dropdown is shown it draws this background as part of its shape
        Rectangle { anchors.fill: parent; radius: 17; color: Svc.BarStyle.pillBg; visible: !styleMenu.isVisible }

        Shimmer {
            id: clockShimmer
            bandWidth: 44
            intensity: 0.20
            duration:  800
        }

        Rectangle {
            anchors.fill: parent
            radius:  17
            color:   Theme.fgMain
            opacity: styleMenu.isVisible ? 0.0 : clockArea.pressed ? 0.18 : (clockArea.containsMouse ? 0.12 : 0.0)
            Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }
    }

    RowLayout {
        id: clockRow
        anchors.centerIn: parent
        spacing: 8

        // The date, or (rolled up on hover) the next event
        Item {
            Layout.preferredWidth:  clockContainer.peek ? eventText.width : dateText.implicitWidth
            Layout.preferredHeight: 18
            clip: true
            Behavior on Layout.preferredWidth { SpringAnimation { spring: 4.5; damping: 0.45; epsilon: 0.5 } }

            Column {
                y: clockContainer.peek ? -18 : 0
                Behavior on y { SpringAnimation { spring: 4.5; damping: 0.45; epsilon: 0.05 } }

                Text {
                    id: dateText
                    height: 18
                    verticalAlignment: Text.AlignVCenter
                    font.family: Theme.textFont; font.pixelSize: 14; font.weight: 600; color: Theme.accent
                }
                Text {
                    id: eventText
                    width:  Math.min(implicitWidth, 280)
                    height: 18
                    verticalAlignment: Text.AlignVCenter
                    text:   clockContainer.nextEvent
                    elide:  Text.ElideRight
                    font.family: Theme.textFont; font.pixelSize: 14; font.weight: 600; color: Theme.accent
                }
            }
        }
        Text { text: "•"; font.pixelSize: 12; color: Theme.fgMuted }
        Text { id: timeText; font.family: Theme.textFont; font.pixelSize: 15; font.weight: 800; color: Theme.fgMain }

        Timer {
            interval: 1000; running: true; repeat: true
            onTriggered: {
                const n = new Date()
                dateText.text = Qt.formatDateTime(n, clockContainer.dateFmt)
                timeText.text = Qt.formatDateTime(n, clockContainer.timeFmt)
            }
        }
        Component.onCompleted: {
            const n = new Date()
            dateText.text = Qt.formatDateTime(n, clockContainer.dateFmt)
            timeText.text = Qt.formatDateTime(n, clockContainer.timeFmt)
        }
    }

    MouseArea {
        id:           clockArea
        anchors.fill: parent
        hoverEnabled: true
        onEntered:  {
            clockShimmer.trigger()
            styleMenu.cancelClose()
            clockContainer.updateNext()
            Svc.CalendarService.ensureFresh()
        }
        onExited:   if (clockContainer.menuOpen) styleMenu.scheduleClose()
        onClicked:  clockContainer.menuOpen = !clockContainer.menuOpen
    }
}
