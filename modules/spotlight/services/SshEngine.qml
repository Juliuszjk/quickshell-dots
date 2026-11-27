import QtQuick
import Quickshell.Io
import Quickshell

// SshEngine — reads ~/.ssh/config and exposes named hosts for Spotlight.
// Wildcards (*) and git-only hosts (User git) are excluded. Results are sorted alphabetically.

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
git_hosts = set()
current = []
try:
    with open(os.path.expanduser('${root.sshConfig}'), 'r') as f:
        for line in f:
            line = line.strip()
            # Host entries only — skip wildcards
            if line.lower().startswith('host '):
                current = [] if '*' in line else line.split()[1:]
                hosts.extend(current)
            # Git-only hosts (e.g. GitHub) can't be opened as a shell
            elif line.lower().split()[:2] == ['user', 'git']:
                git_hosts.update(current)
except: pass
hosts = [h for h in hosts if h not in git_hosts]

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
