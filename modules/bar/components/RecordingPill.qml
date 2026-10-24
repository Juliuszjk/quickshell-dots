import QtQuick
import "../../../theme.js" as Theme
import "../../../services" as Svc

// RecordingPill — shown in the bar while Svc.ScreenRecorder records: a red dot
// and the time; a click stops the recording. The dot blinks by stepping its
// opacity, so the bar redraws twice a second rather than every frame.

Rectangle {
    id: root

    visible: Svc.ScreenRecorder.recording
    width:   visible ? row.implicitWidth + 24 : 0
    height:  34
    radius:  height / 2
    color:   mouse.containsMouse ? Qt.alpha(Theme.accentRed, 0.22) : Svc.BarStyle.pillBg
    Behavior on color { ColorAnimation { duration: 120 } }

    property bool blink: true
    Timer {
        interval: 600
        repeat:   true
        running:  root.visible
        onTriggered: root.blink = !root.blink
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 9; height: 9; radius: 4.5
            color: Theme.accentRed
            opacity: root.blink ? 1 : 0.35
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Svc.ScreenRecorder.elapsedText
            font.family: Theme.textFont; font.pixelSize: 14; font.weight: 700
            font.features: { "tnum": 1 }
            color: Theme.accentRed
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape:  Qt.PointingHandCursor
        onClicked:    Svc.ScreenRecorder.stop()
    }
}
