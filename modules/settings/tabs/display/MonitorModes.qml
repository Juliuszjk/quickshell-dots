import QtQuick
import Quickshell
import Quickshell.Io

// MonitorModes — the monitor list and the two-step resolution / refresh-rate picker
// for Settings → Display → Monitor. Picking a resolution narrows the rates (and the
// other way round); once both are staged the mode is applied live and saved to
// hyprland.lua through scripts/set-monitor-mode. Refreshes while `active`.

Item {
    id: root

    property bool active: false
    readonly property int refreshRate: 8000

    // ── STATE ─────────────────────────────────────────────────────────────────
    property var    monitors:    []
    property string monitorName: ""
    property string monitorRes:  ""
    property int    monitorHz:   0
    property bool   showModes:   false

    property var    allModes:            []
    property var    visibleResolutions:  []
    property var    visibleRefreshRates: []
    property string stagedRes:           ""
    property int    stagedHz:            0

    // ── READERS ───────────────────────────────────────────────────────────────
    Process {
        id: procMonInfo
        command: ["bash", "-c", "hyprctl -j monitors 2>/dev/null | jq -r '.[] | \"\\(.name)|\\(.width)x\\(.height)|\\(.refreshRate|floor)\"'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(text).trim().split("\n").filter(l => l.length > 0)
                let mons = []
                let foundCurrent = false
                lines.forEach(l => {
                    const p = l.split("|")
                    if (p.length >= 3) {
                        mons.push({ name: p[0], res: p[1], hz: parseInt(p[2], 10) })
                        if (p[0] === root.monitorName) foundCurrent = true
                    }
                })
                root.monitors = mons
                if (mons.length > 0 && (!root.monitorName || !foundCurrent)) {
                    root.monitorName = mons[0].name
                    root.monitorRes  = mons[0].res
                    root.monitorHz   = mons[0].hz
                }
                Qt.callLater(root.loadModes)
            }
        }
    }

    Process {
        id: procModes
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(text).trim().split("\n").filter(l => l.length > 0)
                let parsedModes = []
                lines.forEach(l => {
                    const m = l.match(/^(\d+x\d+)@([\d.]+)/)
                    if (!m) return
                    const res = m[1]
                    const hz  = Math.floor(parseFloat(m[2]))
                    if (!parsedModes.some(pm => pm.res === res && pm.hz === hz))
                        parsedModes.push({ res: res, hz: hz })
                })
                root.allModes = parsedModes
                root.updateVisibleModes()
            }
        }
    }

    Timer {
        interval: root.refreshRate
        repeat:   true
        running:  root.active
        onTriggered: root.refresh()
    }

    function refresh() { procMonInfo.running = true }

    function loadModes() {
        if (!root.monitorName) return
        procModes.command = ["bash", "-c",
            "hyprctl -j monitors 2>/dev/null | jq -r --arg n \"$1\" '.[] | select(.name == $n) | .availableModes[]' 2>/dev/null | sort -t@ -k2 -rn | uniq",
            "modes", root.monitorName]
        procModes.running = true
    }

    // ── SELECTION ─────────────────────────────────────────────────────────────
    function selectMonitor(name) {
        const mon = root.monitors.find(m => m.name === name)
        if (!mon) return
        root.monitorName = mon.name
        root.monitorRes  = mon.res
        root.monitorHz   = mon.hz
        root.stagedRes   = ""
        root.stagedHz    = 0
        root.loadModes()
    }

    function selectRes(r) {
        root.stagedRes = root.stagedRes === r ? "" : r
        root.checkAndApply()
    }

    function selectHz(h) {
        root.stagedHz = root.stagedHz === h ? 0 : h
        root.checkAndApply()
    }

    function unique(arr) { return arr.filter((v, i) => arr.indexOf(v) === i) }

    // Options left for the half that isn't staged yet
    function updateVisibleModes() {
        let vRes = root.allModes.map(m => m.res)
        let vHz  = root.allModes.map(m => m.hz)

        if (root.stagedRes !== "" && root.stagedHz === 0)
            vHz = root.allModes.filter(m => m.res === root.stagedRes).map(m => m.hz)
        else if (root.stagedHz !== 0 && root.stagedRes === "")
            vRes = root.allModes.filter(m => m.hz === root.stagedHz).map(m => m.res)

        root.visibleResolutions = root.unique(vRes).sort((a, b) => {
            const pa = a.split("x"), pb = b.split("x")
            return (pb[0] * pb[1]) - (pa[0] * pa[1])
        })
        root.visibleRefreshRates = root.unique(vHz).sort((a, b) => b - a)
    }

    // ── APPLY ─────────────────────────────────────────────────────────────────
    function checkAndApply() {
        if (root.stagedRes !== "" && root.stagedHz !== 0) {
            const mode = root.stagedRes + "@" + root.stagedHz
            Quickshell.execDetached(["hyprctl", "eval",
                "hl.monitor({ output = '" + root.monitorName + "', mode = '" + mode + "', position = 'auto', scale = '1' })"])
            Quickshell.execDetached([Quickshell.shellDir + "/scripts/set-monitor-mode", root.monitorName, mode])

            root.monitorRes = root.stagedRes
            root.monitorHz  = root.stagedHz
            root.monitors = root.monitors.map(m => {
                if (m.name === root.monitorName) { m.res = root.stagedRes; m.hz = root.stagedHz }
                return m
            })

            root.stagedRes = ""
            root.stagedHz  = 0
            root.showModes = false
        }
        root.updateVisibleModes()
    }
}
