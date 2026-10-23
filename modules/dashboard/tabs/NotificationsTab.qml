import QtQuick
import "../../../services" as Svc
import "../../notifications" as Notif

// NotificationsTab — the notification history, always unfolded; opening the tab
// marks everything as read.

Item {
    id: root

    property bool active: true

    implicitWidth:  520
    implicitHeight: center.implicitHeight

    onActiveChanged: if (active) Svc.NotificationService.markAllRead()

    Notif.NotificationCenter {
        id: center
        width:          parent.width
        centerExpanded: true
    }
}
