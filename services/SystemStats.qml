pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// SystemStats — CPU and RAM usage in percent and the uptime, read straight from
// /proc (no subprocesses), plus the OS name from /etc/os-release. CPU usage is the
// busy share of the jiffies between two reads. Polls only while `running` is
// true; the Dashboard binds it to its visibility.

Singleton {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property int interval: 4000

    // ── STATE ─────────────────────────────────────────────────────────────────
    property bool running: false
    property int  cpu:     0
    property int  ram:     0
    property int  uptime:  0   // seconds since boot

    readonly property string osName: (osFile.text().match(/^NAME="?([^"\n]+)"?/m) || [])[1] || "Linux"

    // "3 h 12 min", "2 d 5 h", "12 min"
    readonly property string uptimeShort: {
        const d = Math.floor(root.uptime / 86400)
        const h = Math.floor(root.uptime % 86400 / 3600)
        const m = Math.floor(root.uptime % 3600 / 60)
        if (d > 0) return d + " d " + h + " h"
        if (h > 0) return h + " h " + m + " min"
        return m + " min"
    }

    property real _prevIdle:  0
    property real _prevTotal: 0

    // blockLoading: reload() reads synchronously, so sample() sees fresh text
    FileView { id: statFile; path: "/proc/stat";    blockLoading: true }
    FileView { id: memFile;  path: "/proc/meminfo"; blockLoading: true }
    FileView { id: upFile;   path: "/proc/uptime";  blockLoading: true }
    FileView { id: osFile;   path: "/etc/os-release"; blockLoading: true }

    Timer {
        interval:         root.interval
        repeat:           true
        running:          root.running
        triggeredOnStart: true
        onTriggered:      root.sample()
    }

    // ── SAMPLING ──────────────────────────────────────────────────────────────
    function sample() {
        statFile.reload()
        memFile.reload()
        upFile.reload()
        root.uptime = Math.floor(Number(upFile.text().split(" ")[0]) || 0)

        // "cpu  user nice system idle iowait irq softirq steal ..."
        const parts = statFile.text().split("\n")[0].trim().split(/\s+/)
        const idle  = Number(parts[4]) + Number(parts[5])
        const total = parts.slice(1).reduce((s, v) => s + Number(v), 0)
        if (isNaN(idle) || isNaN(total)) return
        const diff  = total - root._prevTotal
        if (diff > 0)   // the first read gives the average since boot
            root.cpu = Math.round((1 - (idle - root._prevIdle) / diff) * 100)
        root._prevIdle  = idle
        root._prevTotal = total

        const mem   = memFile.text()
        const totalKb  = Number((mem.match(/MemTotal:\s+(\d+)/)     || [])[1] || 0)
        const availKb  = Number((mem.match(/MemAvailable:\s+(\d+)/) || [])[1] || 0)
        if (totalKb > 0) root.ram = Math.round((totalKb - availKb) / totalKb * 100)
    }
}
