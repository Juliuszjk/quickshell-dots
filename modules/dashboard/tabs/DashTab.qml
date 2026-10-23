import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../tiles" as Tiles

// DashTab — the Dashboard's main tab, Caelestia's dashboard grid with our controls
// (layout "D5"): weather and user on top, clock / calendar / sliders below, the
// toggles row at the bottom and the media column on the right.

RowLayout {
    id: root

    property bool active: true
    readonly property var mediaTile: media

    signal closeRequested()
    signal settingsRequested()
    signal performanceRequested()
    signal calendarRequested(string dateStr)
    signal powerAction(string action)

    spacing: Theme.gapCard

    // Calendar and weather refresh when the Dashboard opens (both cache, so it's cheap)
    onActiveChanged: if (active) {
        Svc.CalendarService.refresh()
        Svc.Weather.refresh()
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
                Layout.preferredHeight: implicitHeight
                Layout.alignment:       Qt.AlignTop
                onPowerAction: act => root.powerAction(act)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.gapCard

            Tiles.ClockTile {
                Layout.fillHeight: true
            }
            Tiles.CalendarTile {
                Layout.fillWidth:      true
                Layout.preferredWidth: 400
                active:       root.active
                onDayClicked: dateStr => root.calendarRequested(dateStr)
            }
            Tiles.SlidersTile {
                Layout.fillHeight: true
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
        onCloseRequested:  root.closeRequested()
    }
}
