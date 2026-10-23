import QtQuick
import QtQuick.Layouts
import "../../theme.js" as Theme

// Tabs — the Dashboard's tab bar after Caelestia's: icon over label, an accent
// line sliding under the current tab and a hairline below. The wheel moves
// between tabs. Controlled: emits selected(index), the owner sets currentIndex.

Item {
    id: root

    property var tabs:         []   // [{ icon, label }]
    property int currentIndex: 0

    signal selected(int index)

    implicitHeight: row.implicitHeight + 6 + 3 + 1

    RowLayout {
        id: row
        anchors { top: parent.top; left: parent.left; right: parent.right }
        spacing: 0

        Repeater {
            id: repeater
            model: root.tabs

            Item {
                id: tab
                required property var modelData
                required property int index
                readonly property bool current: index === root.currentIndex

                Layout.fillWidth:       true
                Layout.preferredWidth:  1   // equal widths
                Layout.preferredHeight: 50

                Rectangle {
                    anchors.centerIn: parent
                    width:  parent.width - 8
                    height: parent.height - 4
                    radius: Theme.radiusInner
                    color:  tabHover.hovered && !tab.current ? Theme.subtleFillHover : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                }

                Column {
                    anchors.centerIn: parent
                    spacing: 2

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text:           tab.modelData.icon
                        font.family:    Theme.iconFont
                        font.pixelSize: 20
                        color:          tab.current ? Theme.accent : Theme.fgMuted
                        Behavior on color { ColorAnimation { duration: 150 } }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text:           tab.modelData.label
                        font.family:    Theme.textFont
                        font.pixelSize: 12
                        font.weight:    tab.current ? 600 : 400
                        color:          tab.current ? Theme.accent : Theme.fgMuted
                        Behavior on color { ColorAnimation { duration: 150 } }
                    }
                }

                HoverHandler { id: tabHover; cursorShape: Qt.PointingHandCursor }
                TapHandler   { onTapped: root.selected(tab.index) }
            }
        }
    }

    // ── INDICATOR ─────────────────────────────────────────────────────────────
    Rectangle {
        readonly property Item currentTab: repeater.itemAt(root.currentIndex)

        y:      row.y + row.height + 6
        x:      currentTab ? currentTab.x + (currentTab.width - width) / 2 : 0
        width:  currentTab ? Math.min(currentTab.width - 24, 64) : 0
        height: 3
        radius: 2
        color:  Theme.accent
        Behavior on x     { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
    }

    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 1
        color:  Theme.outline
    }

    WheelHandler {
        onWheel: (event) => {
            const next = root.currentIndex + (event.angleDelta.y < 0 ? 1 : -1)
            if (next >= 0 && next < root.tabs.length) root.selected(next)
        }
    }
}
