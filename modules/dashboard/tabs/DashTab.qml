import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../tiles" as Tiles

// DashTab — the Dashboard's main tab, Caelestia's dashboard grid with our controls
// (layout "D5"): weather and user on top, clock / calendar / sliders below, the
// toggles row at the bottom and the media column on the right, which the
// per-app mixer covers while it is open (right-click on the volume slider).

RowLayout {
    id: root

    property bool active: true
    // The drawer's Space shortcut plays / pauses only while the tile shows
    readonly property var mediaTile: mixer.shown ? null : media
    readonly property bool mixerOpen: mixer.shown
    function closeMixer() { mixer.close() }
    // The calendar tile's class panel, folded by Escape before the drawer closes
    readonly property bool calendarPanelOpen: calendar.panelOpen
    function closeCalendarPanel() { calendar.closePanel() }

    signal closeRequested()
    signal settingsRequested()
    signal performanceRequested()
    signal mediaRequested()
    signal calendarRequested(string dateStr)
    signal powerAction(string action)

    spacing: Theme.gapCard

    // Calendar and weather refresh when the Dashboard opens (only if their data is stale)
    onActiveChanged: if (active) {
        Svc.CalendarService.ensureFresh()
        Svc.Weather.refresh()
    } else {
        mixer.close()
    }

    ColumnLayout {
        Layout.alignment: Qt.AlignTop
        spacing: Theme.gapCard

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.gapCard

            Tiles.WeatherTile {
                Layout.preferredWidth: 260
                Layout.fillHeight:     true
            }
            Tiles.UserTile {
                Layout.fillWidth:       true
                Layout.preferredWidth:  400
                Layout.fillHeight:      true
                onPowerAction: act => root.powerAction(act)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.gapCard

            Tiles.ClockTile {
                Layout.fillHeight: true
                active:            root.active
            }
            Tiles.CalendarTile {
                id: calendar
                Layout.fillWidth:      true
                Layout.preferredWidth: 400
                active:       root.active
                onDayClicked: dateStr => root.calendarRequested(dateStr)
            }
            Tiles.SlidersTile {
                Layout.fillHeight: true
                onMixerRequested:  mixer.toggle()
            }
        }

        Tiles.ControlsTile {
            Layout.fillWidth:       true
            active:                 root.active
            onCloseRequested:       root.closeRequested()
            onSettingsRequested:    root.settingsRequested()
            onPerformanceRequested: root.performanceRequested()
        }
    }

    Tiles.MediaTile {
        id: media
        Layout.fillHeight: true
        covered:           mixer.shown
        onMediaRequested:  root.mediaRequested()

        // ── APP MIXER ─────────────────────────────────────────────────────────
        // Children of the tile, so the layout leaves them alone. Any click or
        // scroll elsewhere on the tab closes the card (a right-click on the
        // volume slider included)
        MouseArea {
            x:               -media.x
            y:               -media.y
            width:           root.width
            height:          root.height
            visible:         mixer.shown
            z:               2
            acceptedButtons: Qt.AllButtons
            onPressed:       mixer.close()
            onWheel:         mixer.close()
        }

        Tiles.AppMixer {
            id: mixer
            anchors.fill: parent
            z:            3
        }
    }
}
