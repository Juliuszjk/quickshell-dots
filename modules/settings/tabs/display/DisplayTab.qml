import QtQuick
import QtQuick.Layouts
import "."
import "../../../../components/controls"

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

                    TabPill {
                        required property string modelData
                        required property int    index
                        text:   modelData
                        active: root.currentTab === index
                        onClicked: {
                            root.currentTab = index
                            const maxScroll = Math.max(0, tabsFlick.contentWidth - tabsFlick.width)
                            if (x < tabsFlick.contentX)
                                tabsFlick.contentX = Math.max(0, x - 8)
                            else if (x + width > tabsFlick.contentX + tabsFlick.width)
                                tabsFlick.contentX = Math.min(maxScroll, x + width - tabsFlick.width + 8)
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

                MonitorTab     { ctx: displayCtx; Layout.fillWidth: true; visible: root.currentTab === 0 }
                VisualsTab     { ctx: displayCtx; Layout.fillWidth: true; visible: root.currentTab === 1 }
                InputTab       { ctx: displayCtx; Layout.fillWidth: true; visible: root.currentTab === 2 }
                PerformanceTab { ctx: displayCtx; Layout.fillWidth: true; visible: root.currentTab === 3 }
                TweaksTab      { ctx: displayCtx; Layout.fillWidth: true; visible: root.currentTab === 4 }
            }
        }
    }
}
