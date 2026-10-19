import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../theme.js" as Theme

Rectangle {
    id: vs

    property string label: ""
    property string icon: ""
    property int valMin: 0
    property int valMax: 100
    property int valStep: 1
    property int currentVal: 50
    property string unit: ""
    property string displayOverride: ""
    property bool isDragging: false
    property bool editing: false

    signal moved(int v)

    height: 62
    radius: 12
    color: Theme.bgCard

    RowLayout {
        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
        spacing: 10

        Label {
            text: vs.icon
            font.family: Theme.iconFont
            font.pixelSize: 18
            color: Theme.accent
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            RowLayout {
                Layout.fillWidth: true

                Label {
                    text: vs.label
                    font.family: Theme.textFont
                    font.pixelSize: 14
                    font.weight: 800
                    color: Theme.fgMain
                    Layout.fillWidth: true
                }

                Item {
                    width: 60
                    height: 22

                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        color: valHover.containsMouse
                               ? Qt.alpha(Theme.accent, 0.12)
                               : "transparent"
                        border.width: vs.editing ? 1 : 0
                        border.color: Qt.alpha(Theme.accent, 0.5)
                        visible: !vs.editing
                        Behavior on color { ColorAnimation { duration: 120 } }

                        Label {
                            anchors.centerIn: parent
                            text: vs.displayOverride !== "" ? vs.displayOverride : (vs.currentVal + vs.unit)
                            font.family: Theme.textFont
                            font.pixelSize: 12
                            font.weight: 800
                            color: Theme.fgMuted
                        }

                        MouseArea {
                            id: valHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                vs.editing = true
                                Qt.callLater(function() { valueInput.forceActiveFocus() })
                            }
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        visible: vs.editing
                        color: Qt.alpha(Theme.accent, 0.12)
                        border.width: 1
                        border.color: Qt.alpha(Theme.accent, 0.5)

                        TextInput {
                            id: valueInput
                            anchors { fill: parent; leftMargin: 6; rightMargin: 6 }
                            verticalAlignment: TextInput.AlignVCenter
                            text: vs.currentVal.toString()
                            font.family: Theme.textFont
                            font.pixelSize: 12
                            font.weight: 800
                            color: Theme.accent
                            selectionColor: Qt.alpha(Theme.accent, 0.35)
                            selectByMouse: true
                            inputMethodHints: Qt.ImhFormattedNumbersOnly
                            validator: IntValidator { bottom: vs.valMin; top: vs.valMax }

                            onActiveFocusChanged: {
                                if (!activeFocus && vs.editing) {
                                    const n = parseInt(text, 10)
                                    if (!isNaN(n)) vs.moved(Math.max(vs.valMin, Math.min(vs.valMax, n)))
                                    vs.editing = false
                                }
                            }
                            onAccepted: {
                                const n = parseInt(text, 10)
                                if (!isNaN(n)) vs.moved(Math.max(vs.valMin, Math.min(vs.valMax, n)))
                                vs.editing = false
                            }
                            Keys.onEscapePressed: {
                                vs.editing = false
                            }
                        }
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                height: 20

                Rectangle {
                    id: vsT
                    width: parent.width
                    height: vs.isDragging ? 20 : 10
                    anchors.verticalCenter: parent.verticalCenter
                    radius: height / 2
                    color: Qt.darker(Theme.bgCard, 1.3)
                    Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
                }

                Rectangle {
                    height: vsT.height
                    radius: vsT.radius
                    anchors.verticalCenter: vsT.verticalCenter
                    width: Math.max(
                        vsT.radius * 2,
                        vsT.width * Math.max(0, Math.min(1, (vs.currentVal - vs.valMin) / Math.max(1, vs.valMax - vs.valMin)))
                    )
                    color: Theme.accent
                    Behavior on width {
                        NumberAnimation {
                            duration: vs.isDragging ? 0 : 80
                            easing.type: Easing.OutQuad
                        }
                    }

                    Rectangle {
                        width: vs.isDragging ? 16 : 12
                        height: width
                        radius: width / 2
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        color: Qt.lighter(Theme.accent, 1.4)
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
                        const r = Math.max(0, Math.min(1, mx / vsT.width))
                        return Math.round((vs.valMin + r * (vs.valMax - vs.valMin)) / vs.valStep) * vs.valStep
                    }

                    onPressed: function(mouse) {
                        vs.isDragging = true
                        vs.moved(calc(mouse.x))
                    }
                    onPositionChanged: function(mouse) {
                        if (pressed) vs.moved(calc(mouse.x))
                    }
                    onReleased: vs.isDragging = false
                    onWheel: function(wheel) {
                        vs.moved(Math.max(vs.valMin, Math.min(vs.valMax, vs.currentVal + (wheel.angleDelta.y > 0 ? vs.valStep : -vs.valStep))))
                    }
                }
            }
        }
    }
}
