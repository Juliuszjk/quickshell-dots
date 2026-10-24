import QtQuick
import ".."
import "../../../components/controls"
import "../../../theme.js" as Theme
import "../../../services" as Svc

// Battery — bar pill with charge % from Svc.Battery (click: time remaining for 5 s).
IconTextButton {
    id: batteryItem

    width: showTime ? 105 : 74
    Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }

    property bool  showTime:   false
    Timer { id: batTimeTimer; interval: 5000; repeat: false; onTriggered: batteryItem.showTime = false }

    // Until UPower answers, show a neutral 50% instead of a blinking empty battery
    property int    cap:        Svc.Battery.ready ? Svc.Battery.percent : 50
    property bool   isCharging: Svc.Battery.charging

    property color battColor: {
        if (isCharging)                         return Theme.accent
        if (cap <= Svc.Battery.batWarnCritical) return Theme.accentRed
        return Theme.fgMain
    }

    icon:        Svc.Battery.getBatIcon(cap, isCharging)
    text:        showTime ? Svc.Battery.timeText : (cap + "%")
    bgColor:     Svc.BarStyle.pillBg
    iconColor:   battColor
    textColor:   battColor
    borderWidth: 0; borderColor: "transparent"; hoverColor: Theme.hoverSpotlight

    onClicked: {
        showTime = !showTime
        if (showTime) batTimeTimer.restart()
        else          batTimeTimer.stop()
    }

    SequentialAnimation {
        running: batteryItem.cap <= Svc.Battery.batWarnCritical && !batteryItem.isCharging
        loops:   Animation.Infinite
        NumberAnimation { target: batteryItem; property: "opacity"; to: 0.3; duration: 500 }
        NumberAnimation { target: batteryItem; property: "opacity"; to: 1.0; duration: 500 }
    }
}
