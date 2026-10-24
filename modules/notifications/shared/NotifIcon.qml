import QtQuick
import Qt5Compat.GraphicalEffects
import "../../../theme.js" as Theme
import "../../../services" as Svc

// NotifIcon — a popup's icon tile: the notification's image (tinted with the
// accent, except chat apps whose image is an avatar) or the app's glyph. The
// owner sets the size and radius.

Rectangle {
    id: root

    property string app:       ""
    property string image:     ""
    property bool   critical:  false
    property real   glyphSize: 22

    readonly property var   exemptApps: ["messenger", "discord", "vesktop", "kde connect", "kdeconnect"]
    readonly property bool  exempt: exemptApps.some(a => String(root.app).toLowerCase().includes(a))
    readonly property color tint:   critical ? Theme.accentRed : Theme.accent
    readonly property bool  ready:  root.image !== "" && img.status === Image.Ready

    color: Qt.alpha(tint, critical ? 0.16 : 0.15)
    clip:  true

    Image {
        id: img
        anchors { fill: parent; margins: Math.round(root.width * 0.1) }
        source:     root.image
        fillMode:   Image.PreserveAspectFit
        smooth:     true
        mipmap:     true
        sourceSize: Qt.size(64, 64)
        visible:    root.ready && root.exempt
        layer.enabled: true
    }

    ColorOverlay {
        anchors.fill: img
        source:  img
        color:   root.tint
        visible: root.ready && !root.exempt
        cached:  true
    }

    Text {
        anchors.centerIn: parent
        visible:        !root.ready
        text:           Svc.NotificationService.appIconGlyph(root.app)
        font.family:    Theme.iconFont
        font.pixelSize: root.glyphSize
        color:          root.tint
    }
}
