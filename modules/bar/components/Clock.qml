import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import ".."
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../../../components/effects"

// Clock — date and time; a click opens the bar style menu (BarStyleMenu).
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

        Text { id: dateText; font.family: Theme.textFont; font.pixelSize: 14; font.weight: 600; color: Theme.accent }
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
        onEntered:  { clockShimmer.trigger(); styleMenu.cancelClose() }
        onExited:   if (clockContainer.menuOpen) styleMenu.scheduleClose()
        onClicked:  clockContainer.menuOpen = !clockContainer.menuOpen
    }
}
