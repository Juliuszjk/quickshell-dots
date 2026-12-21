pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../utils"

// Hypr — active workspace and the per-workspace window map for the bar, plus the
// window → glyph rule (class, or the title for terminal apps and web apps;
// Icons.fallback when nothing matches). Glyphs prefer the own app-icon font, so
// draw them with Icons.fontFor(glyph).
// Titles, focus, urgency and workspaces are kept live by Quickshell's Hyprland IPC;
// hyprctl is only asked for a new window's class (lastIpcObject).

Singleton {
    id: root

    property alias wsMap: hyCache.wsMap
    property int activeWsId: Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1
    // A special workspace (scratchpad) open on the focused monitor. focusedWorkspace
    // keeps naming the normal workspace under it, so this is read from the monitor
    readonly property bool specialShown: (Hyprland.focusedMonitor?.lastIpcObject?.specialWorkspace?.name ?? "") !== ""

    // Class from the last IPC snapshot, or the Wayland app id
    function classOf(t) { return t?.lastIpcObject?.class || t?.wayland?.appId || "" }

    // Icons.forApp walks the whole map, so results are cached per class + title.
    // The object is only mutated, never reassigned: getIcon runs inside bindings, and
    // writing a property there would be a binding loop.
    readonly property var _iconCache: ({ size: 0, map: {} })

    function getIcon(cls, title) {
        const c   = root._iconCache
        // Keyed on the own font's readiness and on the Claude Code probe too, so glyphs
        // resolved before either changed are redone (reading them also makes the calling
        // bindings depend on them)
        const key = (Icons.appFontReady ? "1" : "0") + root.claudeRev + "\n" + (cls || "") + "\n" + (title || "")
        const hit = c.map[key]
        if (hit !== undefined) return hit
        if (c.size > 500) { c.map = {}; c.size = 0 }
        const icon = root._resolveIcon(cls, title)
        c.map[key] = icon
        c.size++
        return icon
    }

    function _resolveIcon(cls, title) {
        const c = (cls || "").toLowerCase()
        // Chromium web apps (class chrome-<site>__-Default): the site, then the title
        const site = c.match(/^chrome-(.+)__/)
        if (site) return Icons.forApp(site[1], "", true) || Icons.forApp(title, Icons.webApp, true)
        const byClass = Icons.forApp(c, "", true)
        if (byClass === "") return Icons.forApp(title, Icons.fallback, true)
        if (root.isTerminal(c)) {
            if (root.claudeTitles.includes(title)) return Icons.forApp("claude", byClass, true)
            return Icons.forCli(title, true) || byClass
        }
        return byClass
    }

    // ── CLAUDE CODE IN TERMINALS ──────────────────────────────────────────────
    // Claude Code titles its terminal after the conversation, so it is found by process:
    // the terminal window nearest above a `claude` process. Probed on window open and
    // close and on a terminal's title change (Claude Code sets the title once it starts).
    // Windows of one terminal process (kitty's Ctrl+Shift+N) share its pid, so they can't
    // be told apart and all get the icon
    property var claudeTitles: []
    property int claudeRev: 0

    Process {
        id: claudeProbe
        // One line per `claude` process: its ancestors, nearest first
        command: ["sh", "-c", "for p in $(pgrep -x claude); do while [ -n \"$p\" ] && [ \"$p\" -gt 1 ]; do "
                            + "p=$(cut -d' ' -f4 /proc/$p/stat 2>/dev/null); printf '%s ' \"$p\"; done; echo; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const terms = (Hyprland.toplevels?.values ?? []).filter(t => root.isTerminal(root.classOf(t)))
                const hosts = new Set()
                for (const line of text.split("\n")) {
                    const pid = line.trim().split(/\s+/).map(Number)
                        .find(p => terms.some(t => t?.lastIpcObject?.pid === p))
                    if (pid !== undefined) hosts.add(pid)
                }
                const titles = terms.filter(t => hosts.has(t?.lastIpcObject?.pid)).map(t => t.title)
                if (titles.join("\n") === root.claudeTitles.join("\n")) return
                root.claudeTitles = titles
                root.claudeRev++
            }
        }
    }

    // At most one probe per interval, however often titles change
    Timer {
        id: claudeProbeTimer
        interval: 500
        onTriggered: if (!claudeProbe.running) claudeProbe.running = true
    }

    function probeClaude() { if (!claudeProbeTimer.running) claudeProbeTimer.start() }

    function isTerminal(cls) {
        const c = (cls || "").toLowerCase()
        return c.includes("kitty") || c.includes("alacritty") || c.includes("foot")
    }

    QtObject {
        id: hyCache
        property var wsMap: ({})
        property string signature: ""
        property bool pending: false

        // Replaces wsMap only when a window moved, opened or closed, so the bar's
        // delegates aren't rebuilt for nothing
        function rebuild() {
            const m = {}
            const list = Hyprland.toplevels?.values ?? []
            for (const tl of list) {
                const id = tl?.workspace?.id
                if (!id) continue
                if (!m[id]) m[id] = []
                m[id].push(tl)
            }
            const sig = Object.keys(m).map(id => id + ":" + m[id].map(t => t.address).join(",")).join(" ")
            if (sig === signature) return
            signature = sig
            wsMap = m
        }

        function scheduleRebuild() {
            if (pending) return
            pending = true
            Qt.callLater(() => { pending = false; rebuild() })
        }

        // No refreshMonitors() here: one racing Quickshell's own initial fetch
        // leaves the focused monitor's active workspace stale
        Component.onCompleted: { rebuild(); claudeProbeTimer.start() }
    }

    Connections {
        target: Hyprland.toplevels
        function onValuesChanged() { hyCache.scheduleRebuild() }
    }

    // A window's workspace arrives after the window itself (at startup and on
    // reload all of them start empty) and changes when it's moved
    Instantiator {
        model: Hyprland.toplevels
        delegate: Connections {
            required property var modelData
            target: modelData
            function onWorkspaceChanged() { hyCache.scheduleRebuild() }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            switch (ev?.name) {
            case "openwindow":
                Hyprland.refreshToplevels()   // the new window's class
                hyCache.scheduleRebuild()
                root.probeClaude()
                break
            case "windowtitlev2": {
                // "address,title": only terminals can start or end Claude Code
                const addr = String(ev.data).split(",")[0].replace(/^0x/, "")
                const t = (Hyprland.toplevels?.values ?? []).find(w => String(w.address).replace(/^0x/, "") === addr)
                if (!t || root.isTerminal(root.classOf(t))) root.probeClaude()
                break
            }
            case "closewindow":
                hyCache.scheduleRebuild()
                root.probeClaude()
                Hyprland.refreshMonitors()    // its special workspace may be gone
                break
            case "movewindow":
            case "activespecial":
                Hyprland.refreshMonitors()    // specialWorkspace in lastIpcObject
                break
            }
        }
    }
}
