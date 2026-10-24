import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../theme.js" as Theme
import "../controls"

// ValueSlider — labelled TrackSlider with a value box that can also be typed into;
// emits moved(v) within [valMin, valMax] in steps of valStep.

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
    property bool editing: false

    signal moved(int v)

    height: 62
    radius: 12
    color: Theme.subtleFill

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

            TrackSlider {
                Layout.fillWidth: true
                value:    vs.currentVal
                from:     vs.valMin
                to:       vs.valMax
                stepSize: vs.valStep
                onMoved:  v => vs.moved(v)
            }
        }
    }
}
