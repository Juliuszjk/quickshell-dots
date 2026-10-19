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
// Changes made outside the shell (hypridle dimming, a plain brightnessctl) don't
// notify, so sysfs is re-read every couple of seconds. A read only counts when the
// sysfs value itself changed since the last read, and never while the shell's own
// writes or the keybind script's are in flight (brightnessctl may apply them a
// moment later), so a dragged slider or a key step doesn't jump back.

Singleton {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property string device:    Hardware.backlight
    readonly property string cacheFile: Quickshell.env("HOME") + "/.cache/quickshell/brightness"
    readonly property int    minPercent: 1
    readonly property string sysDir:     "/sys/class/backlight/" + root.device
    readonly property int    pollMs:     2000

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
        onExited: { settle.restart(); root._flush() }
    }

    // ── READ ──────────────────────────────────────────────────────────────────
    // The value is taken in onLoaded: right after reload() text() can still hold
    // the previous read
    FileView { id: maxFile; path: root.sysDir + "/max_brightness"; blockLoading: true; printErrors: false }
    FileView {
        id: curFile
        path:        root.sysDir + "/brightness"
        printErrors: false
        onLoaded:    root._apply(parseInt(text(), 10))
    }

    property int _lastRaw: -1

    function read() { curFile.reload() }

    function _apply(cur) {
        const max = parseInt(maxFile.text(), 10)
        if (isNaN(cur) || !(max > 0) || cur === root._lastRaw) return
        root._lastRaw = cur
        // Our own write landing (or a stale value) while the shell is still writing
        if (setProc.running || root._pending >= 0 || settle.running) return
        root.percent = Math.round(cur * 100 / max)
    }

    // Quiet period after the shell's last write, until it shows up in sysfs
    Timer { id: settle; interval: 1500 }

    Timer {
        interval:         root.pollMs
        repeat:           true
        running:          true
        triggeredOnStart: true
        onTriggered:      root.read()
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
            settle.restart()   // the script's brightnessctl write may land a moment later
            root.stepped()
        }
    }
}
