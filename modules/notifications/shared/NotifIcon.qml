import QtQuick
import Qt5Compat.GraphicalEffects
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../../../utils"

// NotifIcon — a popup's icon tile: the notification's image or the app's glyph.
// Theme icons are tinted with the accent (except chat apps, whose image is an
// avatar); pictures (files, raw image data: screenshots, covers) show as they
// are. The owner sets the size and radius.

Rectangle {
    id: root

    property string app:       ""
    property string image:     ""
    property bool   critical:  false
    property real   glyphSize: 22

    readonly property var   exemptApps: ["messenger", "discord", "vesktop", "kde connect", "kdeconnect"]
    // A theme icon arrives as image://icon/<name>, a file as image://icon//<path>
    readonly property bool  themeIcon: root.image.startsWith("image://icon/") && !root.image.startsWith("image://icon//")
    readonly property bool  exempt: !themeIcon || exemptApps.some(a => String(root.app).toLowerCase().includes(a))
    readonly property string source: root.image.startsWith("image://icon//")
        ? "file://" + root.image.slice("image://icon/".length) : root.image
    readonly property color tint:   critical ? Theme.accentRed : Theme.accent
    readonly property bool  ready:  root.image !== "" && img.status === Image.Ready
    readonly property bool  picture: root.ready && root.exempt

    // A picture fills the whole tile (rounded like it); an icon sits inset on the tint
    color: root.picture ? "transparent" : Qt.alpha(tint, critical ? 0.16 : 0.15)
    clip:  true

    Rectangle { id: tileMask; anchors.fill: parent; radius: root.radius; visible: false }

    Image {
        id: img
        anchors { fill: parent; margins: root.exempt ? 0 : Math.round(root.width * 0.1) }
        source:     root.source
        fillMode:   root.exempt ? Image.PreserveAspectCrop : Image.PreserveAspectFit
        smooth:     true
        mipmap:     true
        sourceSize: Qt.size(96, 96)
        visible:    root.picture
        layer.enabled: root.picture
        layer.effect: OpacityMask { maskSource: tileMask }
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
        font.family:    Icons.fontFor(text)
        font.pixelSize: root.glyphSize
        color:          root.tint
    }
}
