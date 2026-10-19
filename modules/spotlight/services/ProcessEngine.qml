import QtQuick
import Quickshell.Io
import Quickshell

// ProcessEngine — lists running processes grouped by name, sorted by RAM usage.
// Emits resultsReady(results) asynchronously after each debounced search call.

Item {
    id: root

    signal resultsReady(var results)

    readonly property int maxResults: 20


    // ── DEBOUNCE ──────────────────────────────────────────────────────────────
    Timer {
        id: debounce
        interval: 200
        property string pendingQuery: ""
        onTriggered: {
            psProcess.command = ["python3", "-c", `
import sys
import subprocess, json

try:
    out = subprocess.check_output(['ps', '-eo', 'pid,%mem,%cpu,comm']).decode('utf-8')
    groups = {}

    for line in out.strip().split('\\n')[1:]:
        parts = line.split(maxsplit=3)
        if len(parts) != 4: continue
        pid, mem, cpu, name = parts
        name = name.strip()
        if name not in groups:
            groups[name] = {"mem": 0.0, "cpu": 0.0, "pids": []}
        groups[name]["mem"] += float(mem)
        groups[name]["cpu"] += float(cpu)
        groups[name]["pids"].append(pid)

    q   = sys.argv[1].lower()
    res = []
    for name, usage in sorted(groups.items(), key=lambda x: x[1]['mem'], reverse=True):
        if q and q not in name.lower(): continue
        count        = len(usage["pids"])
        display_name = f"{name} ({count} threads)" if count > 1 else name
        res.append({
            "name":     display_name,
            "iconText": "󰒓",
            "action":   "kill -9 " + " ".join(usage["pids"]),
            "desc":     f"RAM: {usage['mem']:.1f}% | CPU: {usage['cpu']:.1f}%",
            "type":     "process"
        })
        if len(res) >= ${root.maxResults}: break

    print(json.dumps(res))
except:
    print("[]")
            `, debounce.pendingQuery]
            psProcess.running = true
        }
    }

    // ── SEARCH ────────────────────────────────────────────────────────────────
    function search(query) {
        debounce.pendingQuery = query.trim()
        debounce.restart()
    }

    // ── PROCESS ───────────────────────────────────────────────────────────────
    Process {
        id: psProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try   { root.resultsReady(JSON.parse(text)) }
                catch (e) { console.warn("ProcessEngine: parse error:", e); root.resultsReady([]) }
            }
        }
    }
}
