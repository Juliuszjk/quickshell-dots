import QtQuick
import Quickshell.Io
import Quickshell

// WindowEngine — fetches open Hyprland windows via hyprctl and provides search.
// Unmapped and zombie (pid -1) windows are excluded from results.

Item {
    id: root

    // ── STATE ─────────────────────────────────────────────────────────────────
    property var windowDb: []

    // ── LOADER ────────────────────────────────────────────────────────────────
Process {
        id: loader
        command: ["hyprctl", "clients", "-j"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.windowDb = JSON.parse(text)
                } catch (e) {
                    console.warn("WindowEngine: parse error:", e)
                }
            }
        }
    }

    function refresh() {
        if (loader.running) return;
        loader.running = true;
    }

    Component.onCompleted: refresh()

    // ── SEARCH ────────────────────────────────────────────────────────────────
    function search(query, limit) {
        const terms = query.trim().toLowerCase().split(/\s+/).filter(t => t.length > 0)
        
        return root.windowDb
            .filter(w => {
                // Exclude unmapped or zombie windows
                if (w.pid === -1 || w.mapped === false) return false
                if (terms.length === 0) return true
                
                const title = (w.title || "").toLowerCase()
                const cls   = (w.class || "").toLowerCase()
                
                // Search both in title and class
                return terms.every(t => title.includes(t) || cls.includes(t))
            })
            .slice(0, limit)
            .map(w => ({
                name:      w.title || w.class || "Unknown Window",
                iconText:  "",
                action:    "address:" + w.address,
                workspace: w.workspace.name,
                type:      "window"
            }))
    }
}
