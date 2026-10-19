import QtQuick
import ".."
import "../../../services" as Svc

// Content — popup stack list bound to NotificationService.popupModel.

Item {
    id: root

    required property int popupWidth
    readonly property alias count: popupList.count

    implicitWidth:  popupWidth
    implicitHeight: popupList.count > 0 ? popupList.contentHeight + 16 : 0

    ListView {
        id:        popupList
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 8 }

        height:                  contentHeight
        model:                   Svc.NotificationService.popupModel
        spacing:                 6
        verticalLayoutDirection: ListView.TopToBottom
        interactive:             false
        clip:                    false
        reuseItems:              false

        delegate: PopupNotification {
            width: popupList.width

            notifId:         model.notifId
            snapApp:         model.app
            snapSummary:     model.summary
            snapBody:        model.body
            snapUrgency:     model.urgency
            snapImage:       model.image
            snapActionsJson: model.actions
        }

        add: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }
        }

        remove: Transition {
            NumberAnimation { property: "opacity"; to: 0; duration: 200; easing.type: Easing.InCubic }
        }

        removeDisplaced: Transition {
            NumberAnimation { properties: "y"; duration: 200; easing.type: Easing.OutCubic }
        }

        addDisplaced: Transition {
            NumberAnimation { properties: "y";       duration: 200; easing.type: Easing.OutCubic }
            NumberAnimation { property:   "opacity"; to: 1;         duration: 100 }
        }
    }
}
