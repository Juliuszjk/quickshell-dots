pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Brightness — single source of truth for the backlight level (percent).
// The OSD and Settings → Display bind to `percent`, so both sliders move together.
// set() updates `percent` right away and writes to the device through brightnessctl,
// one write at a time (the newest pending value wins).
// The `brightness` keybind script writes the cache file below after each step;
// that is reported as stepped() so the OSD can pop up.

Singleton {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property string device:    Hardware.backlight
    readonly property string cacheFile: Quickshell.env("HOME") + "/.cache/quickshell/brightness"
    readonly property int    minPercent: 1

    // ── STATE ─────────────────────────────────────────────────────────────────
    property int percent: 100

    signal stepped()

    // ── ACTIONS ───────────────────────────────────────────────────────────────
    function set(p) {
        root.percent  = Math.max(root.minPercent, Math.min(100, Math.round(p)))
        root._pending = root.percent
        if (!setProc.running) root._flush()
    }

    property int _pending: -1

    function _flush() {
        if (root._pending < 0) return
        setProc.command = ["brightnessctl", "-q", "-d", root.device, "set", root._pending + "%"]
        root._pending   = -1
        setProc.running = true
    }

    Process {
        id: setProc
        onExited: root._flush()
    }

    // ── READ ──────────────────────────────────────────────────────────────────
    // Machine output: device,class,current,percent%,max
    Process {
        running: true
        command: ["brightnessctl", "-m", "-d", root.device]
        stdout: StdioCollector {
            onStreamFinished: {
                const n = parseInt(String(text).split(",")[3], 10)
                if (!isNaN(n)) root.percent = n
            }
        }
    }

    FileView {
        id: cache
        path:         root.cacheFile
        watchChanges: true
        preload:      true
        printErrors:  false
        property bool ready: false
        onFileChanged: reload()
        onLoaded: {
            if (!cache.ready) { cache.ready = true; return }
            const n = parseInt(text().trim(), 10)
            if (isNaN(n)) return
            root.percent = n
            root.stepped()
        }
    }
}
