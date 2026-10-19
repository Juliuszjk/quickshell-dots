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

    signal closeRequested()
    signal powerAction(string action)
    signal batteryToggleRequested()
    signal settingsRequested()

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
        height: Math.ceil(layout.implicitHeight + 75)
        radius: Theme.radiusOuter
        color:  Qt.alpha(Theme.bgCard, 0.8)
        border.width: 1
        border.color: Theme.border

        Behavior on height {
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }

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

        ColumnLayout {
            id: layout
            anchors { fill: parent; margins: 12 }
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

            Loader {
                Layout.fillWidth: true
                active:           root.hubVisible
                sourceComponent: Component {
                    Cards.BatteryHealthCard {
                        width:  parent ? parent.width : root.panelW - 24
                        active: root.batteryCardActive
                    }
                }
            }

            Loader {
                id:               mediaLoader
                Layout.fillWidth: true
                active:           root.hubVisible && root.loadMedia
                sourceComponent:  mediaCardComponent
            }

            Loader {
                id:               calendarLoader
                Layout.fillWidth: true
                active:           root.hubVisible && root.loadCalendar
                sourceComponent:  calendarCardComponent
            }

            Loader {
                id:               notifLoader
                Layout.fillWidth: true
                active:           root.hubVisible && root.loadNotifs
                sourceComponent:  notifCardComponent
            }
        }
    }
}
