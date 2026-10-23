import QtQuick
import QtQuick.Shapes
import "../../../services" as Svc
import "../../../theme.js" as Theme

// ForecastGraph — daily highs as a filled curve and lows as a dashed one, one
// column per day with the high above its point, the low below, then the day's
// icon and name (today in the accent). `days` is Svc.Weather.forecast:
// [{ date, temp_max, temp_min, id }].

Item {
    id: root

    property var days: []

    readonly property int  count:   days.length
    readonly property real colW:    count > 0 ? width / count : width
    readonly property real footer:  46                     // icon + day name
    readonly property real padTop:  26                     // room for the high labels
    readonly property real padLow:  24                     // room for the low labels
    readonly property real plotH:   Math.max(1, height - footer)

    readonly property real tMax: count ? Math.max(...days.map(d => d.temp_max)) : 1
    readonly property real tMin: count ? Math.min(...days.map(d => d.temp_min)) : 0

    function xAt(i) { return (i + 0.5) * root.colW }
    function yAt(t) {
        const span = Math.max(1, root.tMax - root.tMin)
        return root.padTop + (root.tMax - t) / span * (root.plotH - root.padTop - root.padLow)
    }

    // Smooth curve through the points: horizontal tangents at each day
    function curve(key) {
        if (root.count === 0) return ""
        let d = "M " + xAt(0) + " " + yAt(root.days[0][key])
        for (let i = 1; i < root.count; i++) {
            const mx = (xAt(i - 1) + xAt(i)) / 2
            d += " C " + mx + " " + yAt(root.days[i - 1][key]) + " " + mx + " " + yAt(root.days[i][key])
               + " " + xAt(i) + " " + yAt(root.days[i][key])
        }
        return d
    }

    readonly property string highPath: curve("temp_max")
    readonly property string lowPath:  curve("temp_min")

    // ── CURVES ────────────────────────────────────────────────────────────────
    Shape {
        anchors.fill: parent
        visible:      root.count > 1
        preferredRendererType: Shape.CurveRenderer

        // Soft fill under the highs
        ShapePath {
            strokeColor: "transparent"
            fillGradient: LinearGradient {
                x1: 0; y1: root.padTop
                x2: 0; y2: root.plotH
                GradientStop { position: 0; color: Qt.alpha(Theme.accent, 0.26) }
                GradientStop { position: 1; color: Qt.alpha(Theme.accent, 0) }
            }
            PathSvg {
                path: root.highPath + " L " + root.xAt(root.count - 1) + " " + root.plotH
                    + " L " + root.xAt(0) + " " + root.plotH + " Z"
            }
        }

        ShapePath {
            fillColor:   "transparent"
            strokeColor: Theme.accent
            strokeWidth: 3
            capStyle:    ShapePath.RoundCap
            PathSvg { path: root.highPath }
        }

        ShapePath {
            fillColor:   "transparent"
            strokeColor: Theme.accentBlue
            strokeWidth: 2
            strokeStyle: ShapePath.DashLine
            dashPattern: [2.5, 2.5]
            capStyle:    ShapePath.FlatCap
            PathSvg { path: root.lowPath }
        }
    }

    // ── DAYS ──────────────────────────────────────────────────────────────────
    Repeater {
        model: root.days

        Item {
            id: day
            required property var modelData
            required property int index

            readonly property bool today: index === 0
            readonly property real hiY:   root.yAt(modelData.temp_max)
            readonly property real loY:   root.yAt(modelData.temp_min)

            x:      root.xAt(index) - width / 2
            width:  root.colW
            height: root.height

            Rectangle {
                x: (parent.width - width) / 2
                y: day.hiY - height / 2
                width: 8; height: 8; radius: 4
                color: Theme.accent
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y:              day.hiY - 26
                text:           day.modelData.temp_max + "°"
                font.family:    Theme.textFont
                font.pixelSize: 13
                font.weight:    600
                color:          Theme.fgMain
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y:              day.loY + 6
                text:           day.modelData.temp_min + "°"
                font.family:    Theme.textFont
                font.pixelSize: 12
                color:          Theme.fgMuted
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y:              root.plotH + 4
                text:           Svc.Weather.iconForId(day.modelData.id, true)
                font.family:    Theme.iconFont
                font.pixelSize: 18
                color:          day.modelData.id === 800 ? Theme.accent : Theme.accentBlue
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom:           parent.bottom
                text:           Svc.Weather.dayLabel(day.modelData.date)
                font.family:    Theme.textFont
                font.pixelSize: 12
                font.weight:    day.today ? 600 : 400
                color:          day.today ? Theme.accent : Theme.fgMuted
            }
        }
    }
}
