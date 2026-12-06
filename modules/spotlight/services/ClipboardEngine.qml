import QtQuick
import Quickshell.Io
import Quickshell

// ClipboardEngine — loads clipboard history from cliphist and provides search.
// Images are decoded to PNG thumbnails cached in ~/.cache/quickshell/cliphist/.

Item {
    id: root

    readonly property int    maxClipItems: 1000
    readonly property string cacheDir:    Quickshell.env("HOME") + "/.cache/quickshell/cliphist"

    // ── STATE ─────────────────────────────────────────────────────────────────
    property var  clipDb: []
    property bool ready:  false

    // ── LOADER ────────────────────────────────────────────────────────────────
    Process {
        id: loader
        command: ["python3", "-c", `
import subprocess, os, json

cache_dir = os.path.expanduser('${root.cacheDir}')
os.makedirs(cache_dir, exist_ok=True)

try:
    out = subprocess.check_output(['cliphist', 'list']).decode('utf-8')
except:
    print("[]"); exit(0)

results = []
for line in out.splitlines():
    if not line: continue
    parts = line.split('\\t', 1)
    if len(parts) < 2: continue

    cid, content = parts[0], parts[1].strip()

    if content.startswith('[[ binary data') or (content.startswith('[[') and 'data' in content):
        img_path = os.path.join(cache_dir, f"{cid}.png")
        if not os.path.exists(img_path):
            os.system(f"cliphist decode {cid} > {img_path}")
        results.append({"id": cid, "text": "Image", "icon": img_path, "type": "clip_image"})
    else:
        display = content.replace('\\n', ' ').replace('\\r', '')
        results.append({"id": cid, "text": display, "icon": "", "type": "clip_text"})

    if len(results) >= ${root.maxClipItems}: break

# Drop thumbnails of entries cliphist no longer holds (deleted, rotated out or re-ided on restore)
live = {line.split('\\t', 1)[0] for line in out.splitlines() if line}
for name in os.listdir(cache_dir):
    if name.endswith('.png') and name[:-4] not in live:
        try: os.remove(os.path.join(cache_dir, name))
        except OSError: pass

print(json.dumps(results))
        `]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.clipDb = JSON.parse(text)
                    root.ready  = true
                } catch (e) { console.warn("ClipboardEngine: parse error:", e) }
            }
        }
    }

    Component.onCompleted: loader.running = true

    // ── REFRESH ───────────────────────────────────────────────────────────────
    // Call refresh() to reload the clipboard history (e.g. when Spotlight opens).
    // Resets ready so callers can react via onReadyChanged.
    function refresh() {
        // A killed run could leave a half-written thumbnail that is never decoded again
        if (loader.running) return
        root.ready  = false
        loader.running = false
        loader.running = true
    }

    // ── SEARCH ────────────────────────────────────────────────────────────────
    function search(query, limit) {
        if (!ready) return []
        const terms = query.trim().toLowerCase().split(/\s+/).filter(t => t.length > 0)
        return root.clipDb
            .filter(item => {
                if (terms.length === 0) return true
                const lower = item.text.toLowerCase()
                return terms.every(t => lower.includes(t))
            })
            .slice(0, limit)
            .map(item => ({
                name:       item.text,
                iconText:   item.type === "clip_text" ? "󰅍" : "",
                iconSource: item.icon,
                action:     item.id,
                type:       item.type
            }))
    }
}
