import QtQuick
import QtQuick.Layouts
import ".."
import "../../../theme.js" as Theme
import "../../../components/widgets"
import "../../../services" as Svc

// Center — collapsible notification panel (the Dashboard's Notifications tab).
// Groups notifications by app via NotificationService.getGroups().

Item {
    id: root

    property bool centerExpanded: false
    property var  groups:         []

    function rebuildGroups() {
        root.groups = Svc.NotificationService.getGroups()
    }

    Connections {
        target: Svc.NotificationService.historyModel
        function onCountChanged() { root.rebuildGroups() }
    }

    Connections {
        target: Svc.NotificationService
        function on_GroupExpandedChanged() { root.rebuildGroups() }
    }

    Component.onCompleted: rebuildGroups()

    implicitHeight: outerCol.implicitHeight

    ColumnLayout {
        id: outerCol
        anchors { top: parent.top; left: parent.left; right: parent.right }
        spacing: 0

        Header {
            Layout.fillWidth: true
            expanded: root.centerExpanded
            onExpandToggled: {
                root.centerExpanded = !root.centerExpanded
                if (root.centerExpanded) Svc.NotificationService.markAllRead()
            }
        }

        // The separator and list slide out together inside one clipped area
        Item {
            id: expandedArea
            readonly property int headGap: 17   // 8 + separator + 8

            Layout.fillWidth: true
            implicitHeight:   root.centerExpanded
                              ? headGap + Math.min(contentCol.implicitHeight, 420)
                              : 0
            clip: true
            Behavior on implicitHeight {
                NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
            }

            Separator {
                y:     8
                width: parent.width
            }

            Flickable {
                anchors { fill: parent; topMargin: expandedArea.headGap }
                contentHeight:  contentCol.implicitHeight
                contentWidth:   width
                clip:           true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id:    contentCol
                    width: parent.width
                    spacing: 6

                    EmptyState {
                        Layout.fillWidth: true
                        visible: Svc.NotificationService.historyModel.count === 0
                    }

                    Repeater {
                        model: root.groups

                        delegate: Group {
                            Layout.fillWidth: true
                        }
                    }

                    Item { implicitHeight: 4 }
                }
            }
        }
    }
}
