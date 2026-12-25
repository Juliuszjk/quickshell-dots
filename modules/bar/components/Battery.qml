import QtQuick
import ".."
import "../../../components/controls"
import "../../../theme.js" as Theme
import "../../../services" as Svc

// Battery — bar pill with the charge as a ring and the percentage from
// Svc.Battery (click: time remaining for 5 s). A bolt sits in the ring while
// charging (it pops a few times when the charger goes in); the ring turns red
// below the low level and the pill blinks at the critical one.
ButtonBase {
    id: batteryItem

    height: 34
    width:  row.implicitWidth + 24
    Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutBack; easing.overshoot: 1.1 } }

    property bool  showTime:   false
    Timer { id: batTimeTimer; interval: 5000; repeat: false; onTriggered: batteryItem.showTime = false }

    // Until UPower answers, show a neutral 50% instead of a blinking empty battery
    property int    cap:        Svc.Battery.ready ? Svc.Battery.percent : 50
    property bool   isCharging: Svc.Battery.charging

    property color battColor: {
        if (isCharging)                    return Theme.accent
        if (cap < Svc.Battery.batWarnLow)  return Theme.accentRed
        return Theme.fgMain
    }

    bgColor:     Svc.BarStyle.pillBg
    hoverColor: Theme.hoverSpotlight

    onClicked: {
        showTime = !showTime
        if (showTime) batTimeTimer.restart()
        else          batTimeTimer.stop()
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7

        // ── RING ──────────────────────────────────────────────────────────────
        BarRing {
            id: ring
            anchors.verticalCenter: parent.verticalCenter
            width:     20
            height:    20
            radius:    8
            thickness: 2.4
            value:     batteryItem.cap / 100
            color:     batteryItem.battColor
            icon:      batteryItem.isCharging ? "󱐋" : ""
            iconSize:  10
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text:           batteryItem.showTime ? Svc.Battery.timeText : (batteryItem.cap + "%")
            font.family:    Theme.textFont
            font.pixelSize: 15
            font.weight:    700
            color:          batteryItem.battColor
        }
    }

    // Plugged in: the bolt pops three times, then stays still
    onIsChargingChanged: if (isCharging) boltPop.restart()
    SequentialAnimation {
        id: boltPop
        loops: 3
        NumberAnimation { target: ring; property: "iconScale"; to: 1.35; duration: 180; easing.type: Easing.OutQuad }
        NumberAnimation { target: ring; property: "iconScale"; to: 1.0;  duration: 260; easing.type: Easing.OutBack }
    }

    SequentialAnimation {
        running: batteryItem.cap <= Svc.Battery.batWarnCritical && !batteryItem.isCharging
        loops:   Animation.Infinite
        NumberAnimation { target: batteryItem; property: "opacity"; to: 0.3; duration: 500 }
        NumberAnimation { target: batteryItem; property: "opacity"; to: 1.0; duration: 500 }
    }
}
