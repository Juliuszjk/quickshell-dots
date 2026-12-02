import QtQuick
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "../../../utils"

// Toast — one short state message (Svc.Toasts.current) as a pill under the OSD.
// It springs up from below, swaps its text in place when the next one replaces
// it (the pill resizes, the icon pops) and drops away when it's done. Accent
// badge for "on" states, muted for "off".

Item {
    id: root

    readonly property var  toast: Svc.Toasts.current
    readonly property bool open:  toast !== null
    readonly property bool shownNow: a > 0.005

    property var shown: ({ icon: "", title: "", detail: "", on: true })

    onToastChanged: {
        if (!toast) return
        const replacing = a > 0.5
        shown = toast
        if (replacing) pop.restart()
    }

    property real a: open ? 1 : 0
    Behavior on a { SpringAnimation { spring: 4.8; damping: root.open ? 0.32 : 0.6; epsilon: 0.002 } }

    implicitWidth:  pill.width
    implicitHeight: pill.height

    HoverHandler { onHoveredChanged: Svc.Toasts.hovered = hovered }
    opacity: Math.max(0, Math.min(1, a * 1.6))
    scale:   0.85 + 0.15 * a
    transform: Translate { y: (1 - root.a) * 26 }

    property real iconScale: 1
    SequentialAnimation {
        id: pop
        NumberAnimation { target: root; property: "iconScale"; to: 1.25; duration: 90; easing.type: Easing.OutQuad }
        SpringAnimation { target: root; property: "iconScale"; to: 1; spring: 5; damping: 0.3; epsilon: 0.002 }
    }

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        width:        row.implicitWidth + 25
        height:       48
        radius:       height / 2
        color:        Colors.bg
        border.width: 1
        border.color: Theme.border
        clip:         true
        Behavior on width { SpringAnimation { spring: 4.5; damping: 0.45; epsilon: 0.1 } }

        Row {
            id: row
            x:       7
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width:  34
                height: 34
                radius: 17
                scale:  root.iconScale
                color:  root.shown.on ? Qt.alpha(Theme.accent, 0.18) : Theme.subtleFillHover
                Behavior on color { ColorAnimation { duration: 150 } }

                Text {
                    anchors.centerIn: parent
                    text:           root.shown.icon
                    font.family:    Theme.iconFont
                    font.pixelSize: 17
                    color:          root.shown.on ? Theme.accent : Theme.fgMuted
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width:          Math.min(implicitWidth, 240)
                text:           root.shown.title
                textFormat:     Text.PlainText
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 13
                font.weight:    700
                color:          Theme.fgMain
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible:        text !== ""
                text:           root.shown.detail
                textFormat:     Text.PlainText
                font.family:    Theme.textFont
                font.pixelSize: 13
                color:          Theme.fgMuted
            }
        }
    }
}
