import QtQuick
import ".."
import "../../../services" as Svc

// NotifActions — a popup's row of action chips; a click runs the action and
// dismisses the popup.

Row {
    id: root

    required property var notif   // the popup row: parsedActions, notifId

    spacing: 6

    Repeater {
        model: root.notif.parsedActions
        delegate: ActionChip {
            required property var modelData
            text: modelData.label
            onClicked: {
                Svc.NotificationService.invokeAction(root.notif.notifId, modelData.id)
                Svc.NotificationService.dismissPopup(root.notif.notifId)
            }
        }
    }
}
