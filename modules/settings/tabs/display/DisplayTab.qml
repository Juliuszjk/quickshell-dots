import QtQuick
import QtQuick.Layouts
import "."
import "display"
import "../../../../theme.js" as Theme

// DisplayTab — Settings → Display: tab bar (Monitor, Visuals, Input, Performance,
// Power & Tweaks) over one shared DisplayRoot.

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    property int currentTab: 0
    readonly property var tabs: ["Monitor", "Visuals", "Input Devices", "Performance", "Power & Tweaks"]

    DisplayRoot {
        id: displayCtx
    }

    Component.onCompleted: displayCtx.refreshAll()

    // The window is only hidden on close, so re-read the config files on every
    // open to pick up edits made outside the shell
    Connections {
        target: root.Window.window
        function onVisibleChanged() {
            if (root.Window.window.visible) displayCtx.refreshAll()
        }
    }

    ColumnLayout {
        id: mainCol
        anchors.fill: parent
        anchors.margins: 30
        spacing: 30

        // ── TAB BAR ───────────────────────────────────────────────────────────
        // Horizontally scrollable via drag & mouse wheel
        Flickable {
            id: tabsFlick
            Layout.fillWidth: true
            Layout.preferredHeight: 36
            contentWidth: tabsRow.width
            contentHeight: height
            clip: true
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds

            Behavior on contentX {
                enabled: !tabsFlick.dragging && !tabsFlick.flicking
                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
            }

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: function(event) {
                    const rawDelta = event.angleDelta.x !== 0 ? event.angleDelta.x : event.angleDelta.y
                    const maxScroll = Math.max(0, tabsFlick.contentWidth - tabsFlick.width)
                    tabsFlick.contentX = Math.max(0, Math.min(maxScroll, tabsFlick.contentX - rawDelta * 0.6))
                    event.accepted = true
                }
            }

            Row {
                id: tabsRow
                spacing: 6

                Repeater {
                    model: root.tabs

                    Rectangle {
                        id: tabBtn
                        required property string modelData
                        required property int index

                        readonly property bool active: root.currentTab === index

                        height: 36
                        width: tabLabel.implicitWidth + 24
                        radius: Theme.radiusInner
                        color: active
                               ? Qt.alpha(Theme.accent, 0.18)
                               : (tabHover.containsMouse
                                  ? Qt.alpha(Theme.fgMain, 0.07)
                                  : "transparent")
                        border.width: 1
                        border.color: active
                                      ? Qt.alpha(Theme.accent, 0.45)
                                      : Theme.outline
                        Behavior on color { ColorAnimation { duration: 100 } }

                        Text {
                            id: tabLabel
                            anchors.centerIn: parent
                            text: modelData
                            color: tabBtn.active ? Theme.accent : Theme.fgMuted
                            font.family: Theme.textFont
                            font.pixelSize: 14
                            font.bold: tabBtn.active
                            Behavior on color { ColorAnimation { duration: 100 } }
                        }

                        MouseArea {
                            id: tabHover
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.currentTab = index
                                const maxScroll = Math.max(0, tabsFlick.contentWidth - tabsFlick.width)
                                const itemLeft = tabBtn.x
                                const itemRight = tabBtn.x + tabBtn.width
                                if (itemLeft < tabsFlick.contentX) {
                                    tabsFlick.contentX = Math.max(0, itemLeft - 8)
                                } else if (itemRight > tabsFlick.contentX + tabsFlick.width) {
                                    tabsFlick.contentX = Math.min(maxScroll, itemRight - tabsFlick.width + 8)
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── CONTENT ───────────────────────────────────────────────────────────
        // Static centered single column
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            // Width limiter for wide screens to keep slider layout clean
            ColumnLayout {
                width: Math.min(parent.width, 800) 
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 25

                // 0: Monitor
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 25
                    visible: root.currentTab === 0
                    MonitorTab { ctx: displayCtx; Layout.fillWidth: true }
                }

                // 1: Visuals
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 25
                    visible: root.currentTab === 1
                    VisualsTab { ctx: displayCtx; Layout.fillWidth: true }
                }

                // 2: Input Devices
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 25
                    visible: root.currentTab === 2
                    InputTab { ctx: displayCtx; Layout.fillWidth: true }
                }

                // 3: Performance
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 25
                    visible: root.currentTab === 3
                    PerformanceTab { ctx: displayCtx; Layout.fillWidth: true }
                }

                // 4: Power & Tweaks
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 25
                    visible: root.currentTab === 4
                    TweaksTab { ctx: displayCtx; Layout.fillWidth: true }
                }
            }
        }
    }
}
