import QtQuick
import QtQuick.Layouts
import ".."

// Group — one app-group block in the notification center list.

ColumnLayout {
    id: root

    required property string appKey
    required property string appName
    required property var    indices

    Layout.fillWidth: true
    spacing: 3

    property bool expanded: NotificationService.isGroupExpanded(appKey)

    GroupHeader {
        Layout.fillWidth: true
        appKey:   root.appKey
        appName:  root.appName
        count:    root.indices.length
        expanded: root.expanded
        onToggleRequested: NotificationService.toggleGroup(root.appKey)
    }

    Item {
        Layout.fillWidth: true
        implicitHeight:   root.expanded ? groupCol.implicitHeight : 0
        clip: true
        Behavior on implicitHeight {
            NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
        }

        ColumnLayout {
            id: groupCol
            anchors { top: parent.top; left: parent.left; right: parent.right }
            spacing: 3

            Repeater {
                model: root.indices
                delegate: CenterItem {
                    Layout.fillWidth: true
                    required property int modelData
                    notifIndex: modelData

                    onDismissRequested: {
                        const nid = NotificationService.historyModel.get(modelData).notifId
                        NotificationService.removeFromHistory(nid)
                    }
                    onActionInvoked: function(nId, aId) {
                        NotificationService.invokeAction(nId, aId)
                    }
                }
            }
        }
    }
}
