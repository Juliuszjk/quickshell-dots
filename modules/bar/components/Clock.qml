import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import "../../../theme.js" as Theme

// Clock
Item {
    id: clockContainer
    required property var win
    required property var barPalette

    height: 34
    width:  clockRow.implicitWidth + 30

    scale: clockArea.pressed ? 0.98 : (clockArea.containsMouse ? 1.02 : 1.0)
    y:     clockArea.pressed ? 1 : 0
    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack;  easing.overshoot: 1.05 } }
    Behavior on y     { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    Rectangle { id: clockMask; anchors.fill: parent; radius: 17; visible: false; antialiasing: true }

    Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: OpacityMask { maskSource: clockMask }

        Rectangle { anchors.fill: parent; color: barPalette.bg }

        Rectangle {
            id: clockShimmer
            width:    44
            height:   parent.height * 2
            rotation: 20
            x: -100; y: -parent.height / 2
            color: "transparent"
            gradient: Gradient {
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.20) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        Rectangle {
            anchors.fill: parent
            color:   Theme.fgMain
            opacity: clockArea.pressed ? 0.18 : (clockArea.containsMouse ? 0.12 : 0.0)
            Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }
    }

    RowLayout {
        id: clockRow
        anchors.centerIn: parent
        spacing: 8

        Text { id: dateText; font.family: Theme.textFont; font.pixelSize: 14; font.weight: 600; color: barPalette.accent }
        Text { text: "•"; font.pixelSize: 12; color: barPalette.textSecondary }
        Text { id: timeText; font.family: Theme.textFont; font.pixelSize: 15; font.weight: 800; color: barPalette.textPrimary }

        Timer {
            interval: 1000; running: true; repeat: true
            onTriggered: {
                const n = new Date()
                dateText.text = Qt.formatDateTime(n, win.clockDateFmt)
                timeText.text = Qt.formatDateTime(n, win.clockTimeFmt)
            }
        }
        Component.onCompleted: {
            const n = new Date()
            dateText.text = Qt.formatDateTime(n, win.clockDateFmt)
            timeText.text = Qt.formatDateTime(n, win.clockTimeFmt)
        }
    }

    NumberAnimation {
        id:       clockShimmerAnim
        target:   clockShimmer
        property: "x"
        from:     -60
        to:       clockContainer.width + 60
        duration: 800
        easing.type: Easing.InOutQuad
    }

    MouseArea {
        id:           clockArea
        anchors.fill: parent
        hoverEnabled: true
        onPressed:  (mouse) => { win.requestHubToggle(); mouse.accepted = true }
        onEntered:  clockShimmerAnim.restart()
    }
}
