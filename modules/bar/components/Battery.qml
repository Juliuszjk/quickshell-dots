import QtQuick
import ".."
import "../../../components/controls"
import "../../../theme.js" as Theme

// Battery — bar pill with charge % (click: time remaining for 5 s). `logic` is Svc.Battery.
IconTextButton {
    id: batteryItem
    required property var win
    required property var barPalette
    required property var logic

    width: showTime ? 105 : 74
    Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }

    property bool  showTime:   false
    Timer { id: batTimeTimer; interval: 5000; repeat: false; onTriggered: batteryItem.showTime = false }

    // Until UPower answers, show a neutral 50% instead of a blinking empty battery
    property int    cap:        logic.ready ? logic.percent : 50
    property bool   isCharging: logic.charging

    property color battColor: {
        if (isCharging)                 return barPalette.accent
        if (cap <= win.batWarnCritical) return Theme.accentRed
        if (cap <= win.batWarnLow)      return Theme.fgMain
        return barPalette.textPrimary
    }

    icon:        logic.getBatIcon(cap, isCharging)
    text:        showTime ? logic.timeText : (cap + "%")
    bgColor:     barPalette.pillBg
    iconColor:   battColor
    textColor:   battColor
    borderWidth: 0; borderColor: "transparent"; hoverColor: barPalette.hoverSpotlight

    onClicked: {
        showTime = !showTime
        if (showTime) batTimeTimer.restart()
        else          batTimeTimer.stop()
    }

    SequentialAnimation {
        running: batteryItem.cap <= win.batWarnCritical && !batteryItem.isCharging
        loops:   Animation.Infinite
        NumberAnimation { target: batteryItem; property: "opacity"; to: 0.3; duration: 500 }
        NumberAnimation { target: batteryItem; property: "opacity"; to: 1.0; duration: 500 }
    }
}
