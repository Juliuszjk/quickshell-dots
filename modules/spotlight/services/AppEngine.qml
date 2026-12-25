import QtQuick
import Quickshell
import Quickshell.Io

// AppEngine — usage-sorted app list from native DesktopEntries. Quickshell reads
// every XDG data dir (flatpak exports included), applies user overrides and updates
// the list live when .desktop files change. Terminal apps are opened in kitty.
// Launch counts live in ~/.cache/quickshell/spotlight_usage.json ({ name: count }).

Item {
    id: root

    readonly property string usageFile: Quickshell.env("HOME") + "/.cache/quickshell/spotlight_usage.json"

    // ── STATE ─────────────────────────────────────────────────────────────────
    property var usage: ({})

    FileView {
        id: usageView
        path:        root.usageFile
        printErrors: false
        onLoaded: {
            try   { root.usage = JSON.parse(text()) || {} }
            catch (e) { root.usage = {} }
        }
    }

    // Visible entries, one per name, most used first
    readonly property var allApps: {
        const seen = new Set()
        const apps = []
        for (const e of DesktopEntries.applications.values) {
            if (e.noDisplay || !e.name || seen.has(e.name)) continue
            seen.add(e.name)
            apps.push(e)
        }
        return apps.sort((a, b) => ((root.usage[b.name] || 0) - (root.usage[a.name] || 0))
                                   || a.name.toLowerCase().localeCompare(b.name.toLowerCase()))
    }

    // ── SEARCH ────────────────────────────────────────────────────────────────
    function search(query, limit) {
        const terms = query.trim().toLowerCase().split(/\s+/).filter(t => t.length > 0)
        return root.allApps
            .filter(e => {
                if (terms.length === 0) return true
                const searchable = [e.name, e.genericName, e.keywords.join(" "), e.execString].join(" ").toLowerCase()
                return terms.every(t => searchable.includes(t))
            })
            .slice(0, limit)
            .map(e => ({ name: e.name, iconSource: e.icon || "", action: e.id, type: "app" }))
    }

    // ── LAUNCH ────────────────────────────────────────────────────────────────
    function launch(id) {
        const e = DesktopEntries.byId(id)
        if (!e) return
        // Quickshell runs with its own MALLOC_CONF (autostart.lua); launched apps must not inherit it
        const clean = ["env", "-u", "MALLOC_CONF"].concat(e.workingDirectory ? ["-C", e.workingDirectory] : [])
        if (e.runInTerminal) Quickshell.execDetached(clean.concat(["kitty", "-e", ...e.command]))
        else                 Quickshell.execDetached(clean.concat(e.command))
    }

    // ── USAGE TRACKING ────────────────────────────────────────────────────────
    function trackUsage(appName) {
        const u = Object.assign({}, root.usage)
        u[appName] = (u[appName] || 0) + 1
        root.usage = u
        usageView.setText(JSON.stringify(u))
    }
}
