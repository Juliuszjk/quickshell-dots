import QtQuick
import QtQuick.Layouts
import "../../components" as Lib
import "../../theme.js" as Theme
import "../notifications" as Notif
import "./cards" as Cards
import "./components/header" as HubHeader

// Content — Hub panel layout (header, control cards, lazy-loaded sections).

Item {
    id: root

    // ── REQUIRED FROM WRAPPER ─────────────────────────────────────────────────
    required property int panelW
    required property int topGap
    required property int rightGap
    required property string profileName
    required property bool hubVisible
    required property bool batteryCardActive
    required property bool loadMedia
    required property bool loadCalendar
    required property bool loadNotifs

    readonly property alias header: header
    readonly property var   mediaCard: mediaLoader.item

    signal closeRequested()
    signal powerAction(string action)
    signal batteryToggleRequested()
    signal settingsRequested()

    // ── REVEAL LOADER ─────────────────────────────────────────────────────────
    // Lazy card slot: once the card loads, its height slides from 0 to full one
    // time, then follows the card exactly (no second animation to chase the
    // card's own height changes).
    component RevealLoader: Item {
        id: slot

        property alias active:          loader.active
        property alias sourceComponent: loader.sourceComponent
        readonly property alias item:   loader.item
        property real  reveal:          0

        Layout.fillWidth:       true
        Layout.preferredHeight: loader.item ? Math.ceil(loader.item.implicitHeight * reveal) : 0
        visible: Layout.preferredHeight > 0   // empty slots take no layout spacing
        clip: reveal < 1

        Loader {
            id: loader
            width: parent.width
            onLoaded: revealAnim.restart()
            onActiveChanged: if (!active) slot.reveal = 0
        }

        NumberAnimation {
            id: revealAnim
            target: slot; property: "reveal"
            from: 0; to: 1
            duration: 220; easing.type: Easing.OutCubic
        }
    }

    // ── LAZY CARD COMPONENTS ──────────────────────────────────────────────────
    Component {
        id: mediaCardComponent
        Cards.MediaCard {
            width:  parent ? parent.width : root.panelW - 24
            onCloseRequested: root.closeRequested()
        }
    }
    Component {
        id: calendarCardComponent
        Cards.CalendarWeatherCard {
            width:  parent ? parent.width : root.panelW - 24
            active: root.hubVisible
            onCloseRequested: root.closeRequested()
        }
    }
    Component {
        id: notifCardComponent
        Lib.Card {
            width: parent ? parent.width : root.panelW - 24
            Notif.NotificationCenter {
                Layout.fillWidth: true
                width: parent.width - Theme.padCard * 2
                x:     Theme.padCard
                y:     Theme.padCard
            }
        }
    }

    // ── PANEL ─────────────────────────────────────────────────────────────────
    Rectangle {
        id:     panel
        width:  root.panelW
        // Follows the content directly: cards animate their own height, a second
        // animation here would lag behind them and squeeze the layout (wobble)
        height: Math.ceil(layout.implicitHeight + layout.anchors.margins * 2)
        radius: Theme.radiusOuter
        color:  Qt.alpha(Theme.bgCard, 0.8)
        border.width: 1
        border.color: Theme.border

        anchors {
            right:       parent.right
            top:         parent.top
            rightMargin: root.rightGap
            topMargin:   root.topGap
        }

        MouseArea {
            anchors.fill:    parent
            acceptedButtons: Qt.AllButtons
            preventStealing: true
            onPressed: (mouse) => mouse.accepted = true
        }

        // Pinned to the top only, so the cards never get squeezed while heights change
        ColumnLayout {
            id: layout
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 12 }
            spacing: Theme.gapCard

            HubHeader.Header {
                id:               header
                Layout.fillWidth: true
                profileName:      root.profileName
                active:           root.hubVisible
                onCloseRequested: root.closeRequested()
                onPowerAction: function(act) {
                    header.expanded = false
                    root.powerAction(act)
                }
            }

            Cards.ButtonsSlidersCard {
                Layout.fillWidth:         true
                active:                   root.hubVisible
                onCloseRequested:         root.closeRequested()
                onBatteryToggleRequested: root.batteryToggleRequested()
                onSettingsRequested:      root.settingsRequested()
            }

            RevealLoader {
                active:           root.hubVisible
                sourceComponent: Component {
                    Cards.BatteryHealthCard {
                        width:  parent ? parent.width : root.panelW - 24
                        active: root.batteryCardActive
                    }
                }
            }

            RevealLoader {
                id:               mediaLoader
                active:           root.hubVisible && root.loadMedia
                sourceComponent:  mediaCardComponent
            }

            RevealLoader {
                id:               calendarLoader
                active:           root.hubVisible && root.loadCalendar
                sourceComponent:  calendarCardComponent
            }

            RevealLoader {
                id:               notifLoader
                active:           root.hubVisible && root.loadNotifs
                sourceComponent:  notifCardComponent
            }
        }
    }
}
