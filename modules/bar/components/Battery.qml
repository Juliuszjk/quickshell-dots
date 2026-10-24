import QtQuick
import QtQuick.Shapes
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
    borderWidth: 0; borderColor: "transparent"; hoverColor: Theme.hoverSpotlight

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
        Item {
            anchors.verticalCenter: parent.verticalCenter
            width:  20
            height: 20

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor:   "transparent"
                    strokeColor: Qt.alpha(Theme.fgMain, 0.15)
                    strokeWidth: 2.4
                    PathAngleArc { centerX: 10; centerY: 10; radiusX: 8; radiusY: 8; startAngle: 0; sweepAngle: 360 }
                }
                ShapePath {
                    fillColor:   "transparent"
                    strokeColor: batteryItem.battColor
                    strokeWidth: 2.4
                    capStyle:    ShapePath.RoundCap
                    PathAngleArc {
                        centerX: 10; centerY: 10; radiusX: 8; radiusY: 8
                        startAngle: -90
                        sweepAngle: 360 * Math.max(0.01, batteryItem.cap / 100)
                    }
                }
            }

            Text {
                id: bolt
                anchors.centerIn: parent
                visible:        batteryItem.isCharging
                text:           "󱐋"
                font.family:    Theme.iconFont
                font.pixelSize: 10
                color:          batteryItem.battColor
            }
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
        NumberAnimation { target: bolt; property: "scale"; to: 1.35; duration: 180; easing.type: Easing.OutQuad }
        NumberAnimation { target: bolt; property: "scale"; to: 1.0;  duration: 260; easing.type: Easing.OutBack }
    }

    SequentialAnimation {
        running: batteryItem.cap <= Svc.Battery.batWarnCritical && !batteryItem.isCharging
        loops:   Animation.Infinite
        NumberAnimation { target: batteryItem; property: "opacity"; to: 0.3; duration: 500 }
        NumberAnimation { target: batteryItem; property: "opacity"; to: 1.0; duration: 500 }
    }
}
