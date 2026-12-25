import QtQuick
import Quickshell.Io
import "../../../../services" as Svc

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
        id: query
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let mons = []
                try { mons = JSON.parse(text) } catch (e) { return }
                root.monitors = mons.map(m => ({
                    name:  m.name,
                    res:   m.width + "x" + m.height,
                    hz:    Math.round(m.refreshRate),
                    modes: m.availableModes.map(s => ({ res: s.split("@")[0], hz: Math.round(parseFloat(s.split("@")[1])) }))
                }))
                root._show(root.monitors.find(m => m.name === root.monitorName) ?? root.monitors[0])
            }
        }
    }

    function _show(mon) {
        if (!mon) return
        root.monitorName = mon.name
        root.monitorRes  = mon.res
        root.monitorHz   = mon.hz
        root.allModes    = mon.modes
        root.updateVisibleModes()
    }

    Timer {
        interval: root.refreshRate
        repeat:   true
        running:  root.active
        onTriggered: root.refresh()
    }

    function refresh() { query.running = true }

    // ── SELECTION ─────────────────────────────────────────────────────────────
    function selectMonitor(name) {
        root.stagedRes = ""
        root.stagedHz  = 0
        root._show(root.monitors.find(m => m.name === name))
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
            Svc.HyprConfig.setMonitorMode(root.monitorName, root.stagedRes + "@" + root.stagedHz)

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
