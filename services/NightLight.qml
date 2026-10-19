pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// NightLight — hyprsunset modes: 0 day (off), 1 evening (4000K), 2 night (2500K).
// The mode lives in /tmp/night_mode_state, which autostart and GameMode also use,
// so changes made outside the shell show up here too. Used by the OSD and Settings.

Singleton {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property string stateFile: "/tmp/night_mode_state"
    readonly property string iconDir:   Quickshell.shellDir + "/assets/icons/notifications"

    readonly property var modes: [
        { label: "Day",     temp: 0,    icon: "clear-sky.png", text: "Day Mode (Disabled)"   },
        { label: "Evening", temp: 4000, icon: "half-moon.png", text: "Evening Mode (4000K)"  },
        { label: "Night",   temp: 2500, icon: "full-moon.png", text: "Night Mode (2500K)"    }
    ]

    // ── STATE ─────────────────────────────────────────────────────────────────
    property int mode: 0

    FileView {
        path:          root.stateFile
        watchChanges:  true
        preload:       true
        printErrors:   false
        onFileChanged: reload()
        onLoaded: {
            const v = parseInt(text().trim(), 10)
            if (!isNaN(v)) root.mode = Math.max(0, Math.min(2, v))
        }
    }

    // ── PUBLIC API ────────────────────────────────────────────────────────────
    function set(target) {
        const m = root.modes[target]
        if (!m) return
        root.mode = target
        const start = m.temp > 0 ? "sleep 0.1; hyprsunset -t " + m.temp + " >/dev/null 2>&1 & disown; " : ""
        Quickshell.execDetached(["bash", "-c",
            "killall -q hyprsunset; " + start
            + "echo " + target + " > " + root.stateFile + "; "
            + "notify-send -h string:x-canonical-private-synchronous:night-notify "
            + "-i \"$1\" 'Night Light' \"$2\"",
            "night-light", root.iconDir + "/" + m.icon, m.text])
    }

    function cycle() { root.set((root.mode + 1) % root.modes.length) }
}
