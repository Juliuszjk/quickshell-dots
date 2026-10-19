import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme
import "../../../services" as Svc
import "weather"

// WeatherView — full weather panel shown in Spotlight's /weather mode.
// Displays a today hero card (icon, temp, sun parabola, feels-like),
// humidity/wind stat pills, and a 7-day forecast with relative temp bars.
// Data comes from the shared Weather service.

Item {
    id: root


    // ── STATE ─────────────────────────────────────────────────────────────────
    property var  currentW:  Svc.Weather.current
    property var  forecastW: Svc.Weather.forecast
    property bool hasData:   currentW !== null

    // Week-wide temp range used to normalise the forecast bar widths
    property real weekMax:  forecastW.length > 0 ? Math.max(...forecastW.map(d => d.temp_max)) : 1
    property real weekMin:  forecastW.length > 0 ? Math.min(...forecastW.map(d => d.temp_min)) : 0
    property real weekSpan: Math.max(1, weekMax - weekMin)

    implicitWidth:  616
    implicitHeight: col.implicitHeight + 24

    // ── LAYOUT ────────────────────────────────────────────────────────────────
    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: 10

        // ── TODAY HERO ────────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            implicitHeight:   heroRow.implicitHeight + 32
            color:  Theme.bgItem
            radius: Theme.radiusInner

            RowLayout {
                id: heroRow
                anchors { fill: parent; margins: 16 }
                spacing: 20

                // Current condition icon
                Text {
                    text:           root.hasData ? currentW.icon : "󰖐"
                    font.family:    Theme.iconFont
                    font.pixelSize: 52
                    color:          Theme.accent
                    verticalAlignment: Text.AlignVCenter
                }

                // Temperature + description + city
                ColumnLayout {
                    spacing: 1

                    RowLayout {
                        spacing: 6
                        Text {
                            text:           root.hasData ? (currentW.temp + "°") : "--°"
                            font.family:    Theme.textFont
                            font.pixelSize: 44
                            font.weight:    Font.Light
                            color:          Theme.fgMain
                        }
                        Text {
                            text:           "C"
                            font.family:    Theme.textFont
                            font.pixelSize: 18
                            color:          Theme.fgMuted
                            Layout.alignment:    Qt.AlignBottom
                            Layout.bottomMargin: 8
                        }
                    }
                    Text {
                        text:           root.hasData ? currentW.desc : "Loading..."
                        font.family:    Theme.textFont
                        font.pixelSize: 15
                        color:          Theme.fgMuted
                    }
                    Row {
                        visible: root.hasData && !!currentW.city
                        spacing: 6
                        opacity: 0.8
                        Text {
                            text:           "󰍎"
                            font.family:    Theme.iconFont
                            font.pixelSize: 12
                            color:          Theme.accent
                        }
                        Text {
                            text:           root.hasData ? currentW.city : ""
                            font.family:    Theme.textFont
                            font.pixelSize: 12
                            color:          Theme.accent
                        }
                    }
                }

                // ── SUN PARABOLA ──────────────────────────────────────────────
                SunArc {
                    Layout.fillWidth:    true
                    Layout.fillHeight:   true
                    Layout.minimumWidth: 160
                    sunrise: root.hasData ? (currentW.sunrise ?? 0) : 0
                    sunset:  root.hasData ? (currentW.sunset  ?? 0) : 0
                }

                // Feels-like temperature
                ColumnLayout {
                    spacing:          4
                    Layout.alignment: Qt.AlignRight | Qt.AlignVCenter

                    Text {
                        text:           "Feels like"
                        font.family:    Theme.textFont
                        font.pixelSize: 11
                        color:          Theme.fgMuted
                        opacity:        0.6
                        Layout.alignment: Qt.AlignHCenter
                    }
                    Text {
                        text:           root.hasData ? (currentW.feels + "°") : "--°"
                        font.family:    Theme.textFont
                        font.pixelSize: 28
                        font.weight:    Font.Light
                        color:          Theme.fgMain
                        Layout.alignment: Qt.AlignHCenter
                    }
                }
            }
        }

        // ── STAT PILLS ────────────────────────────────────────────────────────
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            StatPill { iconLabel: "󰖎"; valueLabel: root.hasData ? currentW.humid : "--"; titleLabel: "Humidity" }
            StatPill { iconLabel: "󰖝"; valueLabel: root.hasData ? currentW.wind  : "--"; titleLabel: "Wind"     }
        }

        // ── FORECAST ──────────────────────────────────────────────────────────
        Rectangle {
            Layout.fillWidth: true
            implicitHeight:   forecastCol.implicitHeight + 24
            color:   Theme.bgItem
            radius:  Theme.radiusInner
            visible: root.forecastW.length > 0

            ColumnLayout {
                id: forecastCol
                anchors { fill: parent; margins: 12 }
                spacing: 0

                Text {
                    text:                "Forecast"
                    font.family:         Theme.textFont
                    font.pixelSize:      11
                    font.capitalization: Font.AllUppercase
                    font.letterSpacing:  1
                    color:               Theme.fgMuted
                    opacity:             0.5
                    Layout.bottomMargin: 8
                }

                Repeater {
                    model: root.forecastW
                    delegate: ForecastRow {
                        weekMin:  root.weekMin
                        weekSpan: root.weekSpan
                    }
                }
            }
        }

        // ── LOADING PLACEHOLDER ───────────────────────────────────────────────
        Text {
            visible:        Svc.Weather.loading && !root.hasData && root.forecastW.length === 0
            text:           "Fetching weather..."
            font.family:    Theme.textFont
            font.pixelSize: 14
            color:          Theme.fgMuted
            Layout.alignment:    Qt.AlignHCenter
            Layout.bottomMargin: 8
        }
    }
}
