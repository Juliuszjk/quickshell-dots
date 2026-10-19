import QtQuick
import Quickshell.Io
import Quickshell

// Scans the wallpaper directory and exposes a sorted list.
// Emits ready() once the wallpaper list has been populated.
// Each entry: { name: string, path: string }

Item {
    id: root

    readonly property string wpDir: Quickshell.env("HOME") + "/Pictures/Wallpapers"

    readonly property var supportedExts: [".jpg", ".jpeg", ".png", ".gif", ".webp"]

    property var wallpapers: []

    signal ready()

    Process {
        id: loader
        command: ["python3", "-c", `
import os, json

d    = os.path.expanduser('${root.wpDir}')
exts = tuple(${JSON.stringify(root.supportedExts)})

try:
    files = [
        {'name': f, 'path': os.path.join(d, f), 'mtime': os.path.getmtime(os.path.join(d, f))}
        for f in os.listdir(d) if f.lower().endswith(exts)
    ]
    files.sort(key=lambda x: x['mtime'], reverse=True)
    print(json.dumps([{'name': x['name'], 'path': x['path']} for x in files]))
except:
    print("[]")
        `]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.wallpapers = JSON.parse(text)
                    root.ready()
                } catch (e) {
                    console.warn("WpEngine: failed to parse wallpaper list:", e)
                }
            }
        }
    }

    Component.onCompleted: loader.running = true
}
