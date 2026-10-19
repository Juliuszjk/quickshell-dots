import QtQuick

Item {
    id: st

    property var shell
    property int val: 50
    property int valMin: 0
    property int valMax: 100
    property bool dragging: false

    signal setVal(int v)
    signal dragStart()
    signal dragEnd()

    height: 20

    Rectangle {
        id: stTrack
        width: parent.width
        height: st.dragging ? 20 : 10
        anchors.verticalCenter: parent.verticalCenter
        radius: height / 2
        color: Qt.darker(shell.cBgAlt, 1.3)
        Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
    }

    Rectangle {
        height: stTrack.height
        radius: stTrack.radius
        width: Math.max(
            stTrack.radius * 2,
            stTrack.width * Math.max(0, Math.min(1, (st.val - st.valMin) / Math.max(1, st.valMax - st.valMin)))
        )
        anchors.verticalCenter: stTrack.verticalCenter
        color: shell.cPrimary
        Behavior on width {
            NumberAnimation {
                duration: st.dragging ? 0 : 80
                easing.type: Easing.OutQuad
            }
        }

        Rectangle {
            width: st.dragging ? 16 : 12
            height: width
            radius: width / 2
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            color: Qt.lighter(shell.cPrimary, 1.4)
            Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }

            Rectangle {
                width: 5
                height: 5
                radius: 2.5
                anchors.centerIn: parent
                color: "white"
                opacity: 0.75
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor

        function calc(mx) {
            return Math.round(Math.max(st.valMin, Math.min(st.valMax, st.valMin + (mx / stTrack.width) * (st.valMax - st.valMin))))
        }

        onPressed: function(mouse) {
            shell.focusCard()
            st.dragStart()
            st.setVal(calc(mouse.x))
        }
        onPositionChanged: function(mouse) {
            if (pressed) st.setVal(calc(mouse.x))
        }
        onReleased: st.dragEnd()
        onWheel: function(wheel) {
            shell.focusCard()
            st.setVal(Math.max(st.valMin, Math.min(st.valMax, st.val + (wheel.angleDelta.y > 0 ? 1 : -1))))
        }
    }
}
