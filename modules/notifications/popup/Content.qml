import QtQuick
import ".."
import "../../../services" as Svc

// Content — popup stack list bound to NotificationService.popupModel.

Item {
    id: root

    required property int popupWidth
    readonly property alias count: popupList.count

    implicitWidth:  popupWidth
    // Follows the content, including a popup that is still rolling up after it was
    // removed, so the window (and its blur) shrinks with it
    implicitHeight: popupList.contentHeight > 0 ? popupList.contentHeight + 16 : 0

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
            id: popup
            width: popupList.width

            notifId:         model.notifId
            snapApp:         model.app
            snapSummary:     model.summary
            snapBody:        model.body
            snapUrgency:     model.urgency
            snapImage:       model.image
            snapActionsJson: model.actions

            // The last one rolls up and fades out (the delegate stays until then);
            // the others just fade, see `remove`
            ListView.onRemove: if (Svc.NotificationService.popupModel.count === 0) rollUp.start()
            SequentialAnimation {
                id: rollUp
                PropertyAction { target: popup; property: "ListView.delayRemove"; value: true }
                PropertyAction { target: popup; property: "clip"; value: true }
                ParallelAnimation {
                    NumberAnimation { target: popup; property: "height";  to: 0; duration: 160; easing.type: Easing.InOutCubic }
                    NumberAnimation { target: popup; property: "opacity"; to: 0; duration: 130; easing.type: Easing.InCubic }
                }
                PropertyAction { target: popup; property: "ListView.delayRemove"; value: false }
            }
        }

        add: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }
        }

        remove: Transition {
            enabled: Svc.NotificationService.popupModel.count > 0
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
