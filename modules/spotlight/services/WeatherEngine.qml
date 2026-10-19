import QtQuick
import Quickshell.Io
import Quickshell

// WeatherEngine — fetches current conditions and 5-day forecast via weather.sh.
// Call refresh() to trigger a fetch; loading turns false when both processes finish.
// Auto-refreshes every refreshInterval ms.

Item {
    id: root

    readonly property string scriptPath: Quickshell.env("HOME") + "/.config/quickshell/utils/scripts/weather.sh"


    // Night hours used by iconForId to pick night vs day variants
    readonly property int nightStart: 18
    readonly property int nightEnd:   6

    // ── STATE ─────────────────────────────────────────────────────────────────
    property var  current:  null
    property var  forecast: []
    property bool loading:  false

    // ── HELPERS ───────────────────────────────────────────────────────────────
    function iconForId(id) {
        const h     = new Date().getHours()
        const night = h < root.nightEnd || h >= root.nightStart
        if (id === 800)             return night ? "󰖔" : "󰖙"   // clear sky
        if (id === 801)             return night ? "󰼱" : "󰖕"   // few clouds
        if (id >= 802 && id <= 804) return "󰖐"                  // clouds
        if (id >= 200 && id <= 232) return "󰖓"                  // thunderstorm
        if (id >= 300 && id <= 321) return "󰖗"                  // drizzle
        if (id >= 500 && id <= 504) return "󰖖"                  // rain
        if (id === 511)             return "󰖒"                  // freezing rain
        if (id >= 520 && id <= 531) return "󰖖"                  // shower rain
        if (id >= 600 && id <= 622) return "󰖘"                  // snow
        if (id >= 701 && id <= 781) return "󰖑"                  // atmosphere (fog/haze)
        return "󰖐"                                               // fallback
    }

    function dayLabel(dateStr) {
        const d     = new Date(dateStr + "T12:00:00")
        const today = new Date()
        if (d.getDate() === today.getDate() && d.getMonth() === today.getMonth()) return "Today"
        return ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][d.getDay()]
    }

    // ── REFRESH ───────────────────────────────────────────────────────────────
    function refresh() {
        root.loading = true
        currentProcess.running  = true
        forecastProcess.running = true
    }

    Process {
        id: currentProcess
        command: [root.scriptPath, "current"]
        stdout: StdioCollector {
            onStreamFinished: {
                try   { root.current = JSON.parse(text) }
                catch (e) { root.current = null }
                if (!forecastProcess.running) root.loading = false
            }
        }
    }

    Process {
        id: forecastProcess
        command: [root.scriptPath, "forecast"]
        stdout: StdioCollector {
            onStreamFinished: {
                try   { root.forecast = JSON.parse(text).days || [] }
                catch (e) { root.forecast = [] }
                if (!currentProcess.running) root.loading = false
            }
        }
    }

    // Auto-refresh timer
    Timer {
        interval:  1800000
        repeat:    true
        running:   true
        onTriggered: root.refresh()
    }
}
