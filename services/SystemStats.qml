pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// SystemStats — CPU and RAM usage, the uptime and the OS name, read straight from
// /proc and /etc/os-release. CPU usage is the busy share of the jiffies between
// two reads. Polls only while `running` is true (the Dashboard binds it to its
// visibility).
// `detailed` adds what only the Performance tab shows: CPU temperature (hwmon),
// the NVIDIA GPU (nvidia-smi, skipped while the card sleeps so polling never
// wakes it), root filesystem usage (df) and network throughput (/proc/net/dev).

Singleton {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property int interval:         4000
    readonly property int detailedInterval: 2000
    readonly property int diskInterval:     30000
    readonly property int historyLength:    30    // network samples kept for the graph
    readonly property string diskMount:     "/"

    // Virtual interfaces would count traffic twice (VPN) or not at all (lo)
    readonly property var netIgnore: /^(lo|tailscale|tun|wg|docker|veth|br-|virbr)/

    // ── STATE ─────────────────────────────────────────────────────────────────
    property bool running:  false
    property bool detailed: false

    property int  cpu:     0
    property int  ram:     0
    property real ramUsedKb:  0
    property real ramTotalKb: 0
    property int  uptime:  0   // seconds since boot

    property real cpuTemp: NaN   // °C

    property string gpuName:    ""
    property bool   gpuAsleep:  false
    property real   gpu:        NaN   // percent
    property real   gpuTemp:    NaN   // °C
    property real   gpuMemUsed:  0    // MiB
    property real   gpuMemTotal: 0

    property real diskUsed:  0   // bytes
    property real diskTotal: 0

    property real netDown:      0   // bytes per second
    property real netUp:        0
    property real netDownTotal: 0   // bytes since the shell started
    property real netUpTotal:   0
    property var  netDownHistory: []
    property var  netUpHistory:   []

    readonly property string osName: (osFile.text().match(/^NAME="?([^"\n]+)"?/m) || [])[1] || "Linux"

    // "Intel Core i7-13700HX" from "13th Gen Intel(R) Core(TM) i7-13700HX"
    readonly property string cpuName: {
        const raw = (cpuInfoFile.text().match(/^model name\s*:\s*(.+)$/m) || [])[1] || "CPU"
        return raw.replace(/\(R\)|\(TM\)|CPU|Processor|\d+th Gen /g, "")
                  .replace(/@.*$/, "").replace(/\s+/g, " ").trim()
    }

    // "3 h 12 min", "2 d 5 h", "12 min"
    readonly property string uptimeShort: {
        const d = Math.floor(root.uptime / 86400)
        const h = Math.floor(root.uptime % 86400 / 3600)
        const m = Math.floor(root.uptime % 3600 / 60)
        if (d > 0) return d + " d " + h + " h"
        if (h > 0) return h + " h " + m + " min"
        return m + " min"
    }

    // "1.4 MB/s", "512 KB", "3.2 GB"
    function formatBytes(b, perSecond) {
        const units = ["B", "KB", "MB", "GB", "TB"]
        let i = 0
        while (b >= 1024 && i < units.length - 1) { b /= 1024; i++ }
        return (i === 0 ? Math.round(b) : b.toFixed(b < 10 ? 1 : 0)) + " " + units[i] + (perSecond ? "/s" : "")
    }

    property real _prevIdle:  0
    property real _prevTotal: 0
    property real _prevRx:    -1
    property real _prevTx:    -1
    property real _prevNetMs: 0
    property real _baseRx:    -1
    property real _baseTx:    -1

    // blockLoading: reload() reads synchronously, so sample() sees fresh text
    FileView { id: statFile;    path: "/proc/stat";       blockLoading: true }
    FileView { id: memFile;     path: "/proc/meminfo";    blockLoading: true }
    FileView { id: upFile;      path: "/proc/uptime";     blockLoading: true }
    FileView { id: netFile;     path: "/proc/net/dev";    blockLoading: true }
    FileView { id: osFile;      path: "/etc/os-release";  blockLoading: true }
    FileView { id: cpuInfoFile; path: "/proc/cpuinfo";    blockLoading: true }
    FileView { id: cpuTempFile; path: root._cpuTempPath;  blockLoading: true }
    FileView {
        id: gpuPmFile
        path: "/sys/bus/pci/devices/" + Hardware.gpuPci + "/power/runtime_status"
        blockLoading: true
    }

    // hwmon numbers change between boots, so the CPU sensor is found by name
    property string _cpuTempPath: ""
    Process {
        running: true
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do [ \"$(cat $h/name)\" = \"$1\" ] && echo $h/temp1_input && break; done",
                  "sh", Hardware.cpuHwmon]
        stdout: StdioCollector { onStreamFinished: root._cpuTempPath = text.trim() }
    }

    Timer {
        interval:         root.detailed ? root.detailedInterval : root.interval
        repeat:           true
        running:          root.running
        triggeredOnStart: true
        onTriggered:      root.sample()
    }

    Timer {
        interval:         root.diskInterval
        repeat:           true
        running:          root.running && root.detailed
        triggeredOnStart: true
        onTriggered:      dfProc.running = true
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
        if (!isNaN(idle) && !isNaN(total)) {
            const diff = total - root._prevTotal
            if (diff > 0)   // the first read gives the average since boot
                root.cpu = Math.round((1 - (idle - root._prevIdle) / diff) * 100)
            root._prevIdle  = idle
            root._prevTotal = total
        }

        const mem     = memFile.text()
        const totalKb = Number((mem.match(/MemTotal:\s+(\d+)/)     || [])[1] || 0)
        const availKb = Number((mem.match(/MemAvailable:\s+(\d+)/) || [])[1] || 0)
        if (totalKb > 0) {
            root.ramTotalKb = totalKb
            root.ramUsedKb  = totalKb - availKb
            root.ram        = Math.round((totalKb - availKb) / totalKb * 100)
        }

        if (root.detailed) root.sampleDetailed()
    }

    function sampleDetailed() {
        if (root._cpuTempPath !== "") {
            cpuTempFile.reload()
            const milli = Number(cpuTempFile.text())
            root.cpuTemp = milli > 0 ? milli / 1000 : NaN
        }

        gpuPmFile.reload()
        root.gpuAsleep = gpuPmFile.text().trim() === "suspended"
        if (!root.gpuAsleep && !gpuProc.running) gpuProc.running = true

        root.sampleNetwork()
    }

    function sampleNetwork() {
        netFile.reload()
        let rx = 0, tx = 0
        for (const line of netFile.text().split("\n").slice(2)) {
            const m = line.trim().match(/^([^:]+):\s*(.*)$/)
            if (!m || root.netIgnore.test(m[1])) continue
            const f = m[2].split(/\s+/)
            rx += Number(f[0]) || 0
            tx += Number(f[8]) || 0
        }

        const now = Date.now()
        if (root._baseRx < 0) { root._baseRx = rx; root._baseTx = tx }
        root.netDownTotal = rx - root._baseRx
        root.netUpTotal   = tx - root._baseTx

        if (root._prevRx >= 0) {
            const secs = Math.max(0.001, (now - root._prevNetMs) / 1000)
            root.netDown = Math.max(0, (rx - root._prevRx) / secs)
            root.netUp   = Math.max(0, (tx - root._prevTx) / secs)
            root.netDownHistory = root.netDownHistory.concat([root.netDown]).slice(-root.historyLength)
            root.netUpHistory   = root.netUpHistory.concat([root.netUp]).slice(-root.historyLength)
        }
        root._prevRx    = rx
        root._prevTx    = tx
        root._prevNetMs = now
    }

    // The graph starts over each time the Performance tab opens
    onDetailedChanged: if (!detailed) {
        root._prevRx = -1
        root._prevTx = -1
        root.netDownHistory = []
        root.netUpHistory   = []
    }

    // ── GPU ───────────────────────────────────────────────────────────────────
    Process {
        id: gpuProc
        command: ["nvidia-smi", "--query-gpu=name,utilization.gpu,temperature.gpu,memory.used,memory.total",
                  "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(/\s*,\s*/)
                if (f.length < 5) return
                root.gpuName     = f[0].replace(/^NVIDIA (GeForce )?/, "").replace(/ Laptop GPU$/, "")
                root.gpu         = Number(f[1])
                root.gpuTemp     = Number(f[2])
                root.gpuMemUsed  = Number(f[3])
                root.gpuMemTotal = Number(f[4])
            }
        }
    }

    // ── DISK ──────────────────────────────────────────────────────────────────
    Process {
        id: dfProc
        command: ["df", "-B1", "--output=size,used", root.diskMount]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = (text.trim().split("\n")[1] || "").trim().split(/\s+/)
                if (f.length < 2) return
                root.diskTotal = Number(f[0]) || 0
                root.diskUsed  = Number(f[1]) || 0
            }
        }
    }
}
