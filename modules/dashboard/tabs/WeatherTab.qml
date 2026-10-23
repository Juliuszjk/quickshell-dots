import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../tiles" as Tiles

// WeatherTab — Caelestia's weather page on Svc.Weather: the city and date with
// sunrise / sunset, the current conditions in a wide pill, humidity / feels like
// / wind cards and the forecast as a row of day cards.

ColumnLayout {
    id: root

    property bool active: true

    readonly property var current: Svc.Weather.current

    spacing: Theme.gapCard

    onActiveChanged: if (active) Svc.Weather.refresh()

    function clock(unix) {
        return unix > 0 ? Qt.formatTime(new Date(unix * 1000), "HH:mm") : "--:--"
    }

    // ── PARTS ─────────────────────────────────────────────────────────────────
    component WeatherStat: Row {
        property string glyph: ""
        property string label: ""
        property string value: ""

        spacing: 8

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text:           parent.glyph
            font.family:    Theme.iconFont
            font.pixelSize: 26
            color:          Theme.accentBlue
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Text {
                text:           parent.parent.label
                font.family:    Theme.textFont
                font.pixelSize: 12
                color:          Theme.fgMuted
            }
            Text {
                text:           parent.parent.value
                font.family:    Theme.textFont
                font.pixelSize: 13
                font.weight:    600
                color:          Theme.fgMain
            }
        }
    }

    component DetailCard: Tiles.Tile {
        property string glyph:  ""
        property string label:  ""
        property string value:  ""
        property color  colour: Theme.accent

        Layout.fillWidth:       true
        Layout.preferredHeight: 64
        radius: Theme.radiusInner

        Row {
            anchors.centerIn: parent
            spacing: 12

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text:           parent.parent.glyph
                font.family:    Theme.iconFont
                font.pixelSize: 24
                color:          parent.parent.colour
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    text:           parent.parent.parent.label
                    font.family:    Theme.textFont
                    font.pixelSize: 12
                    color:          Theme.fgMuted
                }
                Text {
                    text:           parent.parent.parent.value
                    font.family:    Theme.textFont
                    font.pixelSize: 13
                    font.weight:    600
                    color:          Theme.fgMain
                }
            }
        }
    }

    // ── HEADER ────────────────────────────────────────────────────────────────
    RowLayout {
        Layout.fillWidth:   true
        Layout.leftMargin:  Theme.padCard
        Layout.rightMargin: Theme.padCard

        Column {
            spacing: 2
            Text {
                text:           root.current?.city || "Loading…"
                font.family:    Theme.textFont
                font.pixelSize: 28
                font.weight:    600
                color:          Theme.fgMain
            }
            Text {
                text:           Qt.locale("en_GB").toString(new Date(), "dddd, d MMMM")
                font.family:    Theme.textFont
                font.pixelSize: 12
                color:          Theme.fgMuted
            }
        }

        Item { Layout.fillWidth: true }

        Row {
            spacing: 24
            WeatherStat { glyph: "󰖜"; label: "Sunrise"; value: root.clock(root.current?.sunrise ?? 0) }
            WeatherStat { glyph: "󰖛"; label: "Sunset";  value: root.clock(root.current?.sunset ?? 0) }
        }
    }

    // ── NOW ───────────────────────────────────────────────────────────────────
    Tiles.Tile {
        Layout.fillWidth:       true
        Layout.preferredHeight: now.implicitHeight + 16
        radius: height / 2

        RowLayout {
            id: now
            anchors.centerIn: parent
            spacing: 22

            Text {
                text:           root.current?.icon ?? "󰖐"
                font.family:    Theme.iconFont
                font.pixelSize: 72
                color:          Theme.accentBlue
            }
            ColumnLayout {
                spacing: -6
                Text {
                    text:           root.current ? root.current.temp + "°C" : "--°"
                    font.family:    Theme.textFont
                    font.pixelSize: 56
                    font.weight:    500
                    color:          Theme.accent
                }
                Text {
                    Layout.leftMargin: 4
                    text:           root.current?.desc ?? ""
                    font.family:    Theme.textFont
                    font.pixelSize: 14
                    color:          Theme.fgMuted
                }
            }
        }
    }

    // ── DETAILS ───────────────────────────────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.gapCard

        DetailCard { glyph: "󰖎"; label: "Humidity";   value: root.current?.humid ?? "--";                       colour: Theme.accentBlue }
        DetailCard { glyph: "󰔏"; label: "Feels like"; value: root.current ? root.current.feels + "°C" : "--"; colour: Theme.accent }
        DetailCard { glyph: "󰖝"; label: "Wind";       value: root.current?.wind ?? "--";                        colour: Theme.fgMuted }
    }

    // ── FORECAST ──────────────────────────────────────────────────────────────
    Text {
        Layout.topMargin:  6
        Layout.leftMargin: Theme.padCard
        visible:        forecast.count > 0
        text:           forecast.count + "-day forecast"
        font.family:    Theme.textFont
        font.pixelSize: 14
        font.weight:    600
        color:          Theme.fgMain
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.gapCard

        Repeater {
            id: forecast
            model: Svc.Weather.forecast

            Tiles.Tile {
                required property var modelData
                required property int index

                Layout.fillWidth:       true
                Layout.preferredHeight: day.implicitHeight + Theme.padCard * 2
                radius: Theme.radiusInner

                ColumnLayout {
                    id: day
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text:           Svc.Weather.dayLabel(parent.parent.modelData.date)
                        font.family:    Theme.textFont
                        font.pixelSize: 14
                        font.weight:    600
                        color:          Theme.accent
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: -4
                        text:           Qt.locale("en_GB").toString(new Date(parent.parent.modelData.date + "T12:00:00"), "d MMM")
                        font.family:    Theme.textFont
                        font.pixelSize: 11
                        color:          Theme.fgMuted
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text:           Svc.Weather.iconForId(parent.parent.modelData.id, true)
                        font.family:    Theme.iconFont
                        font.pixelSize: 34
                        color:          Theme.accentBlue
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text:           parent.parent.modelData.temp_min + "° / " + parent.parent.modelData.temp_max + "°"
                        font.family:    Theme.textFont
                        font.pixelSize: 12
                        font.weight:    600
                        color:          Theme.fgMain
                    }
                }
            }
        }
    }
}
