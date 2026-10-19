import QtQuick
import Quickshell.Io
import Quickshell

// SshEngine — reads ~/.ssh/config and exposes named hosts for Spotlight.
// Wildcards (*) are excluded. Results are sorted alphabetically.

Item {
    id: root

    readonly property string sshConfig: Quickshell.env("HOME") + "/.ssh/config"

    // ── STATE ─────────────────────────────────────────────────────────────────
    property var sshDb: []

    // ── LOADER ────────────────────────────────────────────────────────────────
    Process {
        id: loader
        command: ["python3", "-c", `
import os, json

hosts = []
try:
    with open(os.path.expanduser('${root.sshConfig}'), 'r') as f:
        for line in f:
            line = line.strip()
            # Host entries only — skip wildcards
            if line.lower().startswith('host ') and '*' not in line:
                hosts.extend(line.split()[1:])
except: pass

res = [{"name": h, "iconText": "󰣀", "desc": "Connect via SSH", "action": h, "type": "ssh"}
       for h in sorted(set(hosts), key=str.lower)]
print(json.dumps(res))
        `]

        stdout: StdioCollector {
            onStreamFinished: {
                try   { root.sshDb = JSON.parse(text) }
                catch (e) { console.warn("SshEngine: parse error:", e) }
            }
        }
    }

    Component.onCompleted: loader.running = true

    // ── SEARCH ────────────────────────────────────────────────────────────────
    function search(query, limit) {
        const q = query.trim().toLowerCase()
        return root.sshDb
            .filter(item => q === "" || item.name.toLowerCase().includes(q))
            .slice(0, limit)
    }
}
