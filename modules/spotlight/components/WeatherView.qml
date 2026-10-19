import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme

// WeatherView — full weather panel shown in Spotlight's /weather mode.
// Displays a today hero card (icon, temp, sun parabola, feels-like),
// humidity/wind stat pills, and a 7-day forecast with relative temp bars.
// Requires a WeatherEngine instance passed as `engine`.

Item {
    id: root


    // ── STATE ─────────────────────────────────────────────────────────────────
    property var engine: null

    property var  currentW:  engine ? engine.current  : null
    property var  forecastW: engine ? engine.forecast : []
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
                Item {
                    Layout.fillWidth:   true
                    Layout.fillHeight:  true
                    Layout.minimumWidth: 160

                    property real now: new Date().getTime() / 1000
                    property real sr:  root.hasData && currentW.sunrise ? currentW.sunrise : new Date().setHours(6,0,0,0) / 1000
                    property real ss:  root.hasData && currentW.sunset  ? currentW.sunset  : new Date().setHours(18,0,0,0) / 1000

                    property bool isDay:    now >= sr && now <= ss
                    property real progress: Math.max(0, Math.min(1, (now - sr) / (ss - sr)))

                    // Parabola geometry (computed from tunables)
                    property real startX: 50
                    property real endX:   width - 35
                    property real baseY:  height - 15
                    property real cpX:    width / 2
                    property real cpY:    4

                    // Update sun position every minute
                    Timer {
                        interval:    60000
                        running:     true
                        repeat:      true
                        onTriggered: parent.now = new Date().getTime() / 1000
                    }

                    // Dashed arc drawn via Canvas
                    Canvas {
                        anchors.fill: parent
                        onWidthChanged:  requestPaint()
                        onHeightChanged: requestPaint()
                        onPaint: {
                            const ctx = getContext("2d")
                            ctx.clearRect(0, 0, width, height)
                            ctx.beginPath()
                            ctx.strokeStyle = Theme.outline
                            ctx.lineWidth   = 2
                            ctx.setLineDash([4, 4])
                            ctx.moveTo(parent.startX, parent.baseY)
                            ctx.quadraticCurveTo(parent.cpX, parent.cpY, parent.endX, parent.baseY)
                            ctx.stroke()
                        }
                    }

                    // Sunrise time label
                    Text {
                        text: { const d = new Date(parent.sr * 1000); return d.getHours() + ":" + (d.getMinutes() < 10 ? "0" : "") + d.getMinutes() }
                        font.family:    Theme.textFont
                        font.pixelSize: 11
                        color:          Theme.fgMuted
                        x: parent.startX - implicitWidth / 2
                        y: parent.baseY  + 8
                    }

                    // Sunset time label
                    Text {
                        text: { const d = new Date(parent.ss * 1000); return d.getHours() + ":" + (d.getMinutes() < 10 ? "0" : "") + d.getMinutes() }
                        font.family:    Theme.textFont
                        font.pixelSize: 11
                        color:          Theme.fgMuted
                        x: parent.endX  - implicitWidth / 2
                        y: parent.baseY + 8
                    }

                    // Sun / moon icon moving along the parabola (Bezier interpolation)
                    Text {
                        property real t: parent.progress
                        text:           parent.isDay ? "󰖙" : "󰖔"
                        font.family:    Theme.iconFont
                        font.pixelSize: 22
                        color:          parent.isDay ? Theme.accent : Theme.fgMuted
                        x: Math.pow(1-t,2)*parent.startX + 2*(1-t)*t*parent.cpX + Math.pow(t,2)*parent.endX - implicitWidth  / 2
                        y: Math.pow(1-t,2)*parent.baseY  + 2*(1-t)*t*parent.cpY  + Math.pow(t,2)*parent.baseY - implicitHeight / 2
                        Behavior on x { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                        Behavior on y { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
                    }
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

            component StatPill: Rectangle {
                property string iconLabel:  ""
                property string valueLabel: ""
                property string titleLabel: ""
                Layout.fillWidth:  true
                implicitHeight:    56
                color:  Theme.bgItem
                radius: Theme.radiusInner

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 10

                    Text {
                        text:           iconLabel
                        font.family:    Theme.iconFont
                        font.pixelSize: 20
                        color:          Theme.accent
                    }
                    ColumnLayout {
                        spacing: 0
                        Text {
                            text:           valueLabel
                            font.family:    Theme.textFont
                            font.pixelSize: 18
                            font.weight:    Font.Medium
                            color:          Theme.fgMain
                        }
                        Text {
                            text:           titleLabel
                            font.family:    Theme.textFont
                            font.pixelSize: 10
                            color:          Theme.fgMuted
                            opacity:        0.6
                        }
                    }
                }
            }

            StatPill { iconLabel: "󰖎"; valueLabel: root.hasData ? currentW.humid : "--"; titleLabel: "Humidity" }
            StatPill { iconLabel: "󰖝"; valueLabel: root.hasData ? currentW.wind  : "--"; titleLabel: "Wind"     }
        }

        // ── 7-DAY FORECAST ────────────────────────────────────────────────────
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
                    text:                "7-day forecast"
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
                    delegate: Item {
                        Layout.fillWidth: true
                        implicitHeight:   42
                        required property var modelData
                        required property int index

                        // Row separator (hidden for first item)
                        Rectangle {
                            anchors { top: parent.top; left: parent.left; right: parent.right }
                            height:  1
                            color:   Theme.outline
                            visible: index > 0
                        }

                        RowLayout {
                            anchors { fill: parent; leftMargin: 4; rightMargin: 4 }
                            spacing: 0

                            // Day name
                            Text {
                                text:           engine ? engine.dayLabel(modelData.date) : ""
                                font.family:    Theme.textFont
                                font.pixelSize: 14
                                font.weight:    text === "Today" ? Font.Medium : Font.Normal
                                color:          text === "Today" ? Theme.accent : Theme.fgMain
                                Layout.preferredWidth: 56
                            }

                            // Condition icon
                            Text {
                                text:           engine ? engine.iconForId(modelData.id) : ""
                                font.family:    Theme.iconFont
                                font.pixelSize: 17
                                color:          Theme.accent
                                Layout.preferredWidth: 28
                                horizontalAlignment:   Text.AlignHCenter
                            }

                            // Condition description
                            Text {
                                text:           modelData.desc
                                font.family:    Theme.textFont
                                font.pixelSize: 13
                                color:          Theme.fgMuted
                                elide:          Text.ElideRight
                                Layout.fillWidth: true
                            }

                            // Min / bar / max temperature
                            RowLayout {
                                spacing: 6

                                Text {
                                    text:           modelData.temp_min + "°"
                                    font.family:    Theme.textFont
                                    font.pixelSize: 13
                                    color:          Theme.fgMuted
                                    opacity:        0.55
                                    Layout.preferredWidth: 32
                                    horizontalAlignment:   Text.AlignRight
                                }

                                // Relative temperature range bar
                                Rectangle {
                                    implicitWidth:  64
                                    implicitHeight: 4
                                    radius: 2
                                    color:  Theme.outline

                                    Rectangle {
                                        x:      ((modelData.temp_min - root.weekMin) / root.weekSpan) * parent.width
                                        width:  Math.max(8, ((modelData.temp_max - modelData.temp_min) / root.weekSpan) * parent.width)
                                        height: parent.height
                                        radius: 2
                                        color:  Theme.accent
                                        opacity: 0.9
                                    }
                                }

                                Text {
                                    text:           modelData.temp_max + "°"
                                    font.family:    Theme.textFont
                                    font.pixelSize: 13
                                    color:          Theme.fgMain
                                    Layout.preferredWidth: 32
                                }
                            }
                        }
                    }
                }
            }
        }

        // ── LOADING PLACEHOLDER ───────────────────────────────────────────────
        Text {
            visible:        engine && engine.loading && !root.hasData && root.forecastW.length === 0
            text:           "Fetching weather..."
            font.family:    Theme.textFont
            font.pixelSize: 14
            color:          Theme.fgMuted
            Layout.alignment:    Qt.AlignHCenter
            Layout.bottomMargin: 8
        }
    }
}
