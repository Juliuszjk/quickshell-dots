import QtQuick
import Quickshell.Io
import Quickshell

// SshEngine — reads ~/.ssh/config and exposes named hosts for Spotlight.
// Wildcards (*) and git-only hosts (User git) are excluded. Results are sorted alphabetically.

Item {
    id: root

    // ── STATE ─────────────────────────────────────────────────────────────────
    property var sshDb: []

    // ── LOADER ────────────────────────────────────────────────────────────────
    FileView {
        path:        Quickshell.env("HOME") + "/.ssh/config"
        printErrors: false
        onLoaded:    root.sshDb = root._parse(text())
    }

    function _parse(config) {
        const hosts = new Set(), gitHosts = new Set()
        let current = []
        for (const line of config.split("\n")) {
            const w = line.trim().split(/\s+/), key = w[0].toLowerCase()
            if (key === "host") {
                current = line.includes("*") ? [] : w.slice(1)
                current.forEach(h => hosts.add(h))
            } else if (key === "user" && w[1]?.toLowerCase() === "git") {
                current.forEach(h => gitHosts.add(h))
            }
        }
        return [...hosts].filter(h => !gitHosts.has(h))
            .sort((a, b) => a.toLowerCase().localeCompare(b.toLowerCase()))
            .map(h => ({ name: h, iconText: "󰣀", desc: "Connect via SSH", action: h, type: "ssh" }))
    }

    // ── SEARCH ────────────────────────────────────────────────────────────────
    function search(query, limit) {
        const q = query.trim().toLowerCase()
        return root.sshDb
            .filter(item => q === "" || item.name.toLowerCase().includes(q))
            .slice(0, limit)
    }
}
