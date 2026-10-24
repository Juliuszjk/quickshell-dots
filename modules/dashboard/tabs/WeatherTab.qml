import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../shared" as Shared
import "../weather" as Weather

// WeatherTab — layout "M1" from the weather mockups: the current conditions in a
// column on the left (a large thin temperature, description, feels like / high /
// low, then humidity, wind and sunrise / sunset), and the forecast on the right
// as a curve of daily highs and lows with each day's icon (Svc.Weather).

RowLayout {
    id: root

    property bool active: true

    readonly property var current: Svc.Weather.current
    readonly property var today:   Svc.Weather.forecast.length > 0 ? Svc.Weather.forecast[0] : null

    spacing: Theme.gapCard

    onActiveChanged: if (active) Svc.Weather.refresh()

    function clock(unix) {
        return unix > 0 ? Qt.formatTime(new Date(unix * 1000), "HH:mm") : "--:--"
    }

    // ── NOW ───────────────────────────────────────────────────────────────────
    Shared.Tile {
        Layout.preferredWidth: 300
        Layout.fillHeight:     true

        ColumnLayout {
            anchors { fill: parent; margins: 22 }
            spacing: 6

            Text {
                Layout.fillWidth: true
                text: (root.current?.city || "Loading…") + " · "
                    + Qt.locale("en_GB").toString(new Date(), "dddd, d MMMM")
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 13
                color:          Theme.fgMuted
            }

            RowLayout {
                Layout.topMargin: 6
                spacing: 14

                // Thin number with a raised degree sign
                Row {
                    Text {
                        text:           root.current?.temp ?? "--"
                        font.family:    Theme.textFont
                        font.pixelSize: 80
                        font.weight:    300
                        font.letterSpacing: -2
                        color:          Theme.fgMain
                    }
                    Text {
                        y:              10
                        text:           "°"
                        font.family:    Theme.textFont
                        font.pixelSize: 32
                        color:          Theme.fgMuted
                    }
                }
                Text {
                    text:           root.current?.icon ?? "󰖐"
                    font.family:    Theme.iconFont
                    font.pixelSize: 52
                    color:          Theme.accentBlue
                }
            }

            Text {
                Layout.fillWidth: true
                text:           root.current?.desc ?? ""
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 16
                color:          Theme.fgMain
            }
            Text {
                Layout.fillWidth: true
                text: root.current ? "Feels like " + root.current.feels + "°"
                        + (root.today ? " · H " + root.today.temp_max + "° L " + root.today.temp_min + "°" : "")
                    : ""
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 13
                color:          Theme.fgMuted
            }

            Item { Layout.fillHeight: true }

            Rectangle {
                Layout.fillWidth:       true
                Layout.preferredHeight: 1
                color: Theme.outline
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.topMargin: 6
                spacing: 7

                Repeater {
                    model: [
                        { label: "Humidity",         value: root.current?.humid ?? "--" },
                        { label: "Wind",             value: root.current?.wind ?? "--" },
                        { label: "Sunrise / sunset", value: root.clock(root.current?.sunrise ?? 0) + " / " + root.clock(root.current?.sunset ?? 0) }
                    ]

                    RowLayout {
                        required property var modelData
                        Layout.fillWidth: true

                        Text {
                            Layout.fillWidth: true
                            text:           parent.modelData.label
                            font.family:    Theme.textFont
                            font.pixelSize: 13
                            color:          Theme.fgMuted
                        }
                        Text {
                            text:           parent.modelData.value
                            font.family:    Theme.textFont
                            font.pixelSize: 13
                            font.features:  { "tnum": 1 }
                            color:          Theme.fgMain
                        }
                    }
                }
            }
        }
    }

    // ── FORECAST ──────────────────────────────────────────────────────────────
    Shared.Tile {
        Layout.fillWidth:       true
        Layout.fillHeight:      true
        Layout.preferredHeight: 290

        ColumnLayout {
            anchors { fill: parent; margins: 16; topMargin: 14 }
            spacing: 4

            Text {
                text:               Svc.Weather.forecast.length + "-day forecast"
                visible:            Svc.Weather.forecast.length > 0
                font.family:        Theme.textFont
                font.pixelSize:     12
                font.capitalization: Font.AllUppercase
                font.letterSpacing: 1
                color:              Theme.fgMuted
            }

            Weather.ForecastGraph {
                Layout.fillWidth:  true
                Layout.fillHeight: true
                days:              Svc.Weather.forecast
            }
        }
    }
}
