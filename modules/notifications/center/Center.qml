import QtQuick
import QtQuick.Layouts
import ".."
import "../../../theme.js" as Theme

// Center — collapsible notification panel embedded in the Hub.
// Groups notifications by app via NotificationService.getGroups().

Item {
    id: root

    property bool centerExpanded: false
    property var  groups:         []

    function rebuildGroups() {
        root.groups = NotificationService.getGroups()
    }

    Connections {
        target: NotificationService.historyModel
        function onCountChanged() { root.rebuildGroups() }
    }

    Connections {
        target: NotificationService
        function on_GroupExpandedChanged() { root.rebuildGroups() }
    }

    Component.onCompleted: rebuildGroups()

    implicitHeight: outerCol.implicitHeight

    ColumnLayout {
        id: outerCol
        anchors { top: parent.top; left: parent.left; right: parent.right }
        spacing: root.centerExpanded ? 8 : 0

        Header {
            Layout.fillWidth: true
            expanded: root.centerExpanded
            onExpandToggled: {
                root.centerExpanded = !root.centerExpanded
                if (root.centerExpanded) NotificationService.markAllRead()
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height:  1
            color:   Theme.outline
            visible: root.centerExpanded
        }

        Item {
            id: expandedArea
            Layout.fillWidth: true
            implicitHeight:   root.centerExpanded
                              ? Math.min(contentCol.implicitHeight, 420)
                              : 0
            clip: true
            Behavior on implicitHeight {
                NumberAnimation { duration: 320; easing.type: Easing.OutExpo }
            }

            Flickable {
                anchors.fill:   parent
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
                        visible: NotificationService.historyModel.count === 0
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
