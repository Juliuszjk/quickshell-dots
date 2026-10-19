import QtQuick
import Quickshell.Io
import Quickshell

// AppEngine — scans .desktop files and provides a usage-sorted app list.
// Respects XDG spec: ~/.local/share/applications overrides /usr/share/applications.
// Terminal apps are automatically wrapped with kitty.

Item {
    id: root

    readonly property string usageFile: Quickshell.env("HOME") + "/.cache/quickshell/spotlight_usage.json"

    // Lowest → highest priority: later dirs override same-named .desktop files
    readonly property var appDirs: [
        "/var/lib/flatpak/exports/share/applications",
        Quickshell.env("HOME") + "/.local/share/flatpak/exports/share/applications",
        "/usr/share/applications",
        Quickshell.env("HOME") + "/.local/share/applications"
    ]

    // ── STATE ─────────────────────────────────────────────────────────────────
    property var allApps: []

    // ── LOADER ────────────────────────────────────────────────────────────────
    Process {
        id: appScanner
        command: ["python3", "-c", `
import os, json, glob

usage_file = os.path.expanduser('${root.usageFile}')
usage = {}
try:
    if os.path.exists(usage_file):
        with open(usage_file, 'r') as f: usage = json.load(f)
except: pass

dirs = [${root.appDirs.map(d => `os.path.expanduser('${d}')`).join(", ")}]
desktop_files = {}

for d in dirs:
    for f in glob.glob(d + '/**/*.desktop', recursive=True):
        desktop_files[os.path.basename(f)] = f

apps = []
for filename, path in desktop_files.items():
    try:
        name = exe = icon = keywords = ""
        nodisplay = terminal = in_entry = False

        with open(path, 'r', encoding='utf-8') as f:
            for line in f:
                line = line.strip()
                if   line == '[Desktop Entry]': in_entry = True;  continue
                elif line.startswith('['):      in_entry = False; continue
                if not in_entry: continue

                ll = line.lower().replace(" ", "")
                if   ll.startswith('nodisplay=true') or ll.startswith('hidden=true'): nodisplay = True
                elif line.startswith('Name=')     and not name:     name     = line[5:]
                elif line.startswith('Exec=')     and not exe:      exe      = line[5:]
                elif line.startswith('Icon=')     and not icon:     icon     = line[5:]
                elif line.startswith('Keywords=') and not keywords: keywords = line[9:]
                elif ll.startswith('terminal=true'):                terminal = True

        if name and exe and not nodisplay:
            # Flatpak wraps file args in @@u ... @@ markers — drop them with the field codes
            clean_exe = exe.split(' %')[0].replace(' @@u', '').replace(' @@', '').strip()
            if terminal: clean_exe = 'kitty -e ' + clean_exe
            
            # Pass the raw icon name to QML. Quickshell's image://icon/ will handle the rest.
            apps.append({'name': name, 'exec': clean_exe, 'icon': icon, 'keywords': keywords})
    except: pass

seen, uniq = set(), []
for a in apps:
    if a['name'] not in seen:
        seen.add(a['name'])
        uniq.append(a)

uniq.sort(key=lambda x: (-usage.get(x['name'], 0), x['name'].lower()))
print(json.dumps(uniq))
        `]

        stdout: StdioCollector {
            onStreamFinished: {
                try   { root.allApps = JSON.parse(text) }
                catch (e) { console.warn("AppEngine: parse error:", e) }
            }
        }
    }

    // Flag file written by inotifywait when any .desktop file changes
    readonly property string flagFile: "/tmp/qs_apps_changed"

    Component.onCompleted: {
        appScanner.running  = true
        inotifyWatcher.running = true
    }

    // ── DIRECTORY WATCHER ─────────────────────────────────────────────────────
    // inotifywait runs indefinitely and touches a flag file on every .desktop
    // change. A lightweight timer polls only that flag file every 500ms —
    // zero overhead when nothing changes, near-instant response when it does.
    Process {
        id: inotifyWatcher
        // inotifywait aborts if any path is missing (e.g. no --user flatpaks yet),
        // so only pass dirs that exist
        command: ["bash", "-c",
            "dirs=(); for d in \"$@\"; do [ -d \"$d\" ] && dirs+=(\"$d\"); done; " +
            "inotifywait -m -q -e create,delete,modify,moved_to,moved_from" +
            " --include '\\.desktop$' \"${dirs[@]}\" 2>/dev/null" +
            " | while read -r line; do touch " + root.flagFile + "; done",
            "inotify-apps"
        ].concat(root.appDirs)
        // Process runs forever — restart if it dies unexpectedly
        onRunningChanged: if (!running) inotifyRestartTimer.restart()
    }

    Timer {
        id:       inotifyRestartTimer
        interval: 5000
        repeat:   false
        onTriggered: if (!inotifyWatcher.running) inotifyWatcher.running = true
    }

    // Poll the flag file every 500ms — cheap stat() call
    Timer {
        interval:         500
        repeat:           true
        running:          true
        triggeredOnStart: false
        onTriggered:      flagChecker.running = true
    }

    Process {
        id: flagChecker
        command: ["bash", "-c",
            "[ -f " + root.flagFile + " ] && rm " + root.flagFile + " && echo CHANGED || echo NOOP"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                if (String(text || "").trim() === "CHANGED")
                    rescanDebounce.restart()
            }
        }
    }

    // Debounce — pacman touches dir many times during install; wait for it to settle
    Timer {
        id:       rescanDebounce
        interval: 800
        repeat:   false
        onTriggered: if (!appScanner.running) appScanner.running = true
    }

    // ── SEARCH ────────────────────────────────────────────────────────────────
    function search(query, limit) {
        const terms = query.trim().toLowerCase().split(/\s+/).filter(t => t.length > 0)
        return root.allApps
            .filter(app => {
                if (terms.length === 0) return true
                const searchable = (app.name + " " + (app.keywords || "") + " " + (app.exec || "")).toLowerCase()
                return terms.every(t => searchable.includes(t))
            })
            .slice(0, limit)
            .map(app => ({ name: app.name, icon: app.icon || "", exec: app.exec, type: "app" }))
    }

    // ── USAGE TRACKING ────────────────────────────────────────────────────────
    function trackUsage(appName) {
        Quickshell.execDetached([
            "python3", "-c",
            "import sys,os,json; f=os.path.expanduser('~/.cache/quickshell/spotlight_usage.json'); " +
            "os.makedirs(os.path.dirname(f),exist_ok=True); " +
            "d=json.load(open(f)) if os.path.exists(f) else {}; " +
            "d[sys.argv[1]]=d.get(sys.argv[1],0)+1; json.dump(d,open(f,'w'))",
            appName
        ])
    }
}
