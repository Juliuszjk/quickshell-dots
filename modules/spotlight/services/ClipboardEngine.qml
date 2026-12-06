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
import subprocess, os, json, hashlib, time

cache_dir = os.path.expanduser('${root.cacheDir}')
os.makedirs(cache_dir, exist_ok=True)

try:
    out = subprocess.check_output(['cliphist', 'list']).decode('utf-8', errors='replace')
except (OSError, subprocess.CalledProcessError):
    print("[]"); exit(0)

# Ids restart from 1 after cliphist wipe: drop the whole cache when the newest id goes back
ids = [int(l.split('\t', 1)[0]) for l in out.splitlines() if l.split('\t', 1)[0].isdigit()]
max_file = os.path.join(cache_dir, '.maxid')
try: last_max = int(open(max_file).read())
except (OSError, ValueError): last_max = 0
newest = max(ids, default=0)
if newest < last_max:
    for name in os.listdir(cache_dir):
        if name.endswith(('.png', '.bad')):
            try: os.remove(os.path.join(cache_dir, name))
            except OSError: pass
with open(max_file, 'w') as f: f.write(str(newest))

results = []
wanted = set()
for line in out.splitlines():
    if not line: continue
    parts = line.split('\t', 1)
    if len(parts) < 2: continue

    cid, content = parts[0], parts[1].strip()

    if content.startswith('[[ binary data') and content.endswith(']]'):
        # The preview (size, format, dimensions) is in the name as a second guard against reused ids
        name = f"{cid}-{hashlib.sha1(content.encode()).hexdigest()[:10]}"
        img_path = os.path.join(cache_dir, name + '.png')
        bad_path = os.path.join(cache_dir, name + '.bad')
        wanted.update((name + '.png', name + '.bad'))
        if not os.path.exists(img_path) and not os.path.exists(bad_path):
            # Decode to a temp file, so a failed or killed decode never leaves a broken thumbnail;
            # a failure is remembered in .bad so it is not retried on every open
            tmp = f"{img_path}.{os.getpid()}.part"
            try:
                with open(tmp, "wb") as f:
                    ok = subprocess.run(["cliphist", "decode", cid], stdout=f).returncode == 0
                if ok and os.path.getsize(tmp) > 0: os.replace(tmp, img_path)
                else:
                    os.remove(tmp)
                    open(bad_path, 'w').close()
            except OSError: pass
        icon = img_path if os.path.exists(img_path) else ""
        results.append({"id": cid, "text": "Image", "icon": icon, "type": "clip_image"})
    else:
        display = content.replace('\\n', ' ').replace('\\r', '')
        results.append({"id": cid, "text": display, "icon": "", "type": "clip_text"})

    if len(results) >= ${root.maxClipItems}: break

# Drop thumbnails of entries cliphist no longer holds (deleted, rotated out or re-ided on restore)
# and temp files of decodes killed over a minute ago (a younger one may belong to a running loader)
now = time.time()
for name in os.listdir(cache_dir):
    path = os.path.join(cache_dir, name)
    try:
        if name.endswith(('.png', '.bad')) and name not in wanted: os.remove(path)
        elif name.endswith('.part') and now - os.path.getmtime(path) > 60: os.remove(path)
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
        // Restarting a running loader is safe: thumbnails are decoded to temp files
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
