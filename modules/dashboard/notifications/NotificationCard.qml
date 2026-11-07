import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../utils"

// NotificationCard — one history entry in the Dashboard's Notifications tab
// (mockup N3): app icon (or the notification's image), "summary · app" in bold,
// one line of body, the time and a dismiss ×. Unread entries carry an accent bar
// on the left edge; hovering marks them read. Pictures show as a thumbnail; a
// click expands a long body and the picture inside the card.

Rectangle {
    id: root

    required property var entry   // a NotificationService.historyModel row

    property bool expanded: false

    // A file path comes wrapped in the icon provider, which always hands back
    // 100×100; load the file itself so pictures keep their real size
    readonly property string imageUrl: entry.image.startsWith("image://icon//")
        ? "file://" + entry.image.slice("image://icon/".length)
        : entry.image
    readonly property bool hasImage:  imageUrl !== ""
    // A picture (screenshot, photo) goes below the text; square images are icons
    // (app / status icons, avatars) and stay in the round slot, however large
    readonly property bool bigImage:  hasImage && probe.status === Image.Ready && probe.implicitWidth >= 200
        && Math.abs(probe.implicitWidth / Math.max(1, probe.implicitHeight) - 1) > 0.1
    readonly property bool expandable: body.truncated || bigImage || root.expanded
    readonly property var  actions: {
        try { return JSON.parse(entry.actions || "[]") } catch (e) { return [] }
    }

    implicitHeight: content.implicitHeight + 20
    radius: Theme.radiusInner
    color:  hover.hovered ? Theme.subtleFillHover : Theme.subtleFill
    clip:   true
    Behavior on color { ColorAnimation { duration: 120 } }

    // "now", "2 min", "3 h" today; the time of day for older entries
    function timeLabel(ms) {
        Svc.NotificationService.timeRefresh   // re-evaluate every 30 s
        const mins = Math.floor((Date.now() - ms) / 60000)
        if (mins < 1)    return "now"
        if (mins < 60)   return mins + " min"
        if (mins < 1440) return Math.floor(mins / 60) + " h"
        return Qt.formatTime(new Date(ms), "HH:mm")
    }

    // Full-size load, only to tell real pictures from avatars and app icons
    Image {
        id: probe
        visible:      false
        source:       root.imageUrl
        asynchronous: true
    }

    HoverHandler { id: hover; cursorShape: root.expandable ? Qt.PointingHandCursor : Qt.ArrowCursor }
    TapHandler   { onTapped: if (root.expandable) root.expanded = !root.expanded }

    // Seen once the pointer rests on it
    Timer {
        interval: 600
        running:  hover.hovered && !root.entry.read
        onTriggered: Svc.NotificationService.markRead(root.entry.notifId)
    }

    // Unread bar along the left edge
    Rectangle {
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom; topMargin: root.radius / 2; bottomMargin: root.radius / 2 }
        width:   3
        radius:  1.5
        color:   root.entry.urgency === 2 ? Theme.accentRed : Theme.accent
        opacity: root.entry.read ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }

    RowLayout {
        id: content
        anchors { top: parent.top; left: parent.left; right: parent.right; margins: 10 }
        anchors.leftMargin:  Theme.padCard
        anchors.rightMargin: Theme.padCard
        spacing: 10

        // ── ICON ──────────────────────────────────────────────────────────────
        Rectangle {
            Layout.alignment:       Qt.AlignTop
            Layout.preferredWidth:  30
            Layout.preferredHeight: 30
            radius: 15
            color:  Theme.bgItem

            // Avatars and app icons sit here; a real picture goes below the text instead
            Rectangle { id: iconMask; anchors.fill: parent; radius: width / 2; visible: false }
            Image {
                id: thumb
                anchors.fill:  parent
                source:        root.bigImage ? "" : root.imageUrl
                fillMode:      Image.PreserveAspectCrop
                asynchronous:  true
                mipmap:        true
                visible:       status === Image.Ready
                layer.enabled: visible
                layer.effect:  OpacityMask { maskSource: iconMask }
            }
            Text {
                anchors.centerIn: parent
                visible:        !thumb.visible
                text:           Svc.NotificationService.appIconGlyph(root.entry.app)
                font.family:    Icons.fontFor(text)
                font.pixelSize: 16
                color:          root.entry.urgency === 2 ? Theme.accentRed : Theme.accent
            }
        }

        // ── TEXT ──────────────────────────────────────────────────────────────
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    Layout.fillWidth: true
                    text:           root.entry.summary.toLowerCase() === root.entry.app.toLowerCase() ? root.entry.summary
                                  : root.entry.summary + " · " + root.entry.app
                    textFormat:     Text.PlainText
                    elide:          Text.ElideRight
                    font.family:    Theme.textFont
                    font.pixelSize: 13
                    font.weight:    700
                    color:          Theme.fgMain
                }
                Text {
                    text:           root.timeLabel(root.entry.timeMs)
                    font.family:    Theme.textFont
                    font.pixelSize: 11
                    color:          Theme.fgMuted
                }

                // Dismiss
                Rectangle {
                    Layout.alignment:       Qt.AlignTop
                    Layout.preferredWidth:  22
                    Layout.preferredHeight: 22
                    radius: 11
                    color:  closeHover.hovered ? Theme.subtleFillHover : "transparent"
                    Behavior on color { ColorAnimation { duration: 110 } }

                    Text {
                        anchors.centerIn: parent
                        text:           "󰅖"
                        font.family:    Theme.iconFont
                        font.pixelSize: 15
                        color:          closeHover.hovered ? Theme.fgMain : Theme.fgMuted
                    }
                    HoverHandler { id: closeHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler   { onTapped: Svc.NotificationService.removeFromHistory(root.entry.notifId) }
                }
            }

            Text {
                id: body
                Layout.fillWidth: true
                visible:          root.entry.body !== ""
                text:             root.entry.body
                textFormat:       Text.PlainText
                wrapMode:         Text.Wrap
                maximumLineCount: root.expanded ? 40 : 1
                elide:            Text.ElideRight
                font.family:      Theme.textFont
                font.pixelSize:   12
                color:            Theme.fgMuted
            }

            // Real pictures (not avatars / app icons): a thumbnail, full width when expanded
            Item {
                id: picture
                Layout.topMargin:       6
                Layout.preferredWidth:  root.expanded ? Math.min(probe.implicitWidth, parent.width) : 120
                Layout.preferredHeight: root.expanded
                    ? Math.min(240, Layout.preferredWidth * probe.implicitHeight / Math.max(1, probe.implicitWidth))
                    : 70
                visible: root.bigImage

                Rectangle { id: picMask; anchors.fill: parent; radius: 10; visible: false }
                Image {
                    id: pic
                    anchors.fill:  parent
                    source:        picture.visible ? root.imageUrl : ""
                    fillMode:      root.expanded ? Image.PreserveAspectFit : Image.PreserveAspectCrop
                    asynchronous:  true
                    mipmap:        true
                    layer.enabled: picture.visible
                    layer.effect:  OpacityMask { maskSource: picMask }
                }
            }

            Flow {
                Layout.fillWidth: true
                Layout.topMargin: 4
                visible: root.actions.length > 0
                spacing: 6

                Repeater {
                    model: root.actions

                    Rectangle {
                        required property var modelData
                        height: 24
                        width:  Math.min(actionLabel.implicitWidth + 18, 160)
                        radius: 12
                        color:  actHover.hovered ? Qt.alpha(Theme.accent, 0.24) : Qt.alpha(Theme.accent, 0.12)
                        Behavior on color { ColorAnimation { duration: 110 } }

                        Text {
                            id: actionLabel
                            anchors.centerIn: parent
                            width:          Math.min(implicitWidth, 142)
                            text:           parent.modelData.label
                            elide:          Text.ElideRight
                            font.family:    Theme.textFont
                            font.pixelSize: 11
                            font.weight:    600
                            color:          Theme.accent
                        }
                        HoverHandler { id: actHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler {
                            onTapped: Svc.NotificationService.invokeAction(root.entry.notifId, parent.modelData.id)
                        }
                    }
                }
            }
        }
    }
}
