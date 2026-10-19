import QtQuick
import ".."
import "../../../components/controls"
import "../../../theme.js" as Theme

// Battery
IconTextButton {
    id: batteryItem
    required property var win
    required property var barPalette
    required property var logic

    width: showTime ? 105 : 74
    Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }

    property bool  showTime:   false
    Timer { id: batTimeTimer; interval: 5000; repeat: false; onTriggered: batteryItem.showTime = false }

    property string status:     String(logic.batStatus.value).trim()
    property int    rawCap:     Number(logic.batCap.value) || 0
    property int    cap:        (rawCap === 0 && status !== "Discharging") ? 50 : rawCap
    property bool   plugged:    String(logic.acOnline.value).trim() === "1"
    property bool   isCharging: plugged || status === "Charging" || status === "Full"

    property color battColor: {
        if (isCharging)                 return barPalette.accent
        if (cap <= win.batWarnCritical) return Theme.accentRed
        if (cap <= win.batWarnLow)      return Theme.fgMain
        return barPalette.textPrimary
    }

    icon:        logic.getBatIcon(cap, isCharging)
    text:        showTime ? logic.batTime.value : (cap + "%")
    bgColor:     barPalette.bg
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

    Rectangle {
        id:      powerSurge
        anchors.centerIn: parent
        width:   batteryItem.width; height: batteryItem.height; radius: batteryItem.height / 2
        color:   "transparent"; border.width: 0; border.color: "transparent"
        opacity: 0; scale: 1.0
    }
    onPluggedChanged: if (plugged) surgeAnim.restart()
    ParallelAnimation {
        id: surgeAnim
        NumberAnimation { target: powerSurge; property: "scale";   from: 1.0; to: 1.45; duration: 520; easing.type: Easing.OutCubic }
        NumberAnimation { target: powerSurge; property: "opacity"; from: 1.0; to: 0.0;  duration: 520; easing.type: Easing.OutCubic }
    }
}
