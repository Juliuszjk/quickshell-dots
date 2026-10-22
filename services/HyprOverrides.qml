pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// HyprOverrides — temporary look overrides (GameMode, FocusMode) written into
// theme.lua, so the file, Hyprland and Settings → Display always agree. The values
// from before the first override are kept in a cache file and written back once
// every layer is released, also across shell restarts.
// Usage: set("game", { "general:gaps_in": 0, ... }) to apply, set("game", null)
// to release; isActive("game") is bindable.

Singleton {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    // Every key any layer may override (all live in theme.lua)
    readonly property var keys: [
        "general:gaps_in", "general:gaps_out", "general:border_size",
        "decoration:rounding", "decoration:inactive_opacity",
        "decoration:shadow:enabled", "decoration:blur:enabled", "animations:enabled"
    ]
    readonly property string cacheFile: Quickshell.env("HOME") + "/.cache/quickshell/hypr-overrides.json"

    // ── STATE ─────────────────────────────────────────────────────────────────
    // orig: { path: value } from before the first layer; layers: { owner: { path: value } }
    property var state: ({ orig: null, layers: {} })
    property var pending: []         // set() calls waiting for the originals to be read
    property string queuedCmd: ""    // a newer write that arrived while one was running

    // Emitted after the files were rewritten (Settings → Display re-reads them)
    signal written()

    function isActive(owner) { return root.state.layers[owner] !== undefined }

    FileView {
        id: cache
        path:         root.cacheFile
        blockLoading: true
        printErrors:  false
    }

    Component.onCompleted: {
        try {
            const s = JSON.parse(cache.text())
            if (s && s.orig && s.layers) root.state = s
        } catch (e) {}
    }

    // ── READ ORIGINALS ────────────────────────────────────────────────────────
    Process {
        id: origProc
        command: ["bash", "-c", HyprConfig.getn + root.keys.map(k => {
            const p = k.split(":")
            return "echo \"" + k + "=$(getn " + p[p.length - 2] + " " + p[p.length - 1] + " '" + HyprConfig.themeLua + "')\""
        }).join("\n")]
        stdout: StdioCollector {
            onStreamFinished: {
                const orig = {}
                String(text).trim().split("\n").forEach(l => {
                    const i = l.indexOf("=")
                    if (i > 0 && l.slice(i + 1) !== "") orig[l.slice(0, i)] = l.slice(i + 1)
                })
                root.state = { orig: orig, layers: root.state.layers }
                const queue = root.pending
                root.pending = []
                queue.forEach(c => root.set(c[0], c[1]))
            }
        }
    }

    // ── WRITE ─────────────────────────────────────────────────────────────────
    Process {
        id: writer
        onExited: {
            if (root.queuedCmd !== "") {
                writer.command = ["bash", "-c", root.queuedCmd]
                root.queuedCmd = ""
                writer.running = true
            } else {
                root.written()
            }
        }
    }

    function run(cmd) {
        if (writer.running) { root.queuedCmd = cmd; return }
        writer.command = ["bash", "-c", cmd]
        writer.running = true
    }

    // ── PUBLIC API ────────────────────────────────────────────────────────────
    function set(owner, values) {
        if (values && !root.state.orig) {
            root.pending = root.pending.concat([[owner, values]])
            if (!origProc.running) origProc.running = true
            return
        }
        if (!root.state.orig) return

        const layers = Object.assign({}, root.state.layers)
        if (values) layers[owner] = values
        else        delete layers[owner]

        // Originals first, then every layer by name ("game" wins over "focus")
        const eff = Object.assign({}, root.state.orig)
        Object.keys(layers).sort().forEach(o => Object.assign(eff, layers[o]))

        // One perl pass, so Hyprland's autoreload sees a single file change
        const subst = [], evals = []
        Object.keys(eff).forEach(k => {
            if (root.state.orig[k] === undefined) return   // key missing from the file
            const p = k.split(":")
            subst.push(HyprConfig.perlSubst(p[p.length - 2], p[p.length - 1], eff[k]))
            evals.push(HyprConfig.evalCmd(k, eff[k]))
        })

        const released = Object.keys(layers).length === 0
        root.state = released ? { orig: null, layers: {} } : { orig: root.state.orig, layers: layers }
        cache.setText(released ? "" : JSON.stringify(root.state))

        root.run("perl -i -0777 -pe '" + subst.join("; ") + "' \"" + HyprConfig.themeLua + "\"\n"
               + evals.join(" >/dev/null\n") + " >/dev/null\n")
    }
}
