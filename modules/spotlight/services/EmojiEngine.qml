import QtQuick
import Quickshell.Io
import Quickshell

// EmojiEngine — loads emoji + math symbol data from CSV files and provides search.
// Results are sorted by usage frequency (most recently used first).
// Data files: spotlight/emoji-data/emoji.csv and math.csv

Item {
    id: root

    readonly property string usageFile: Quickshell.env("HOME") + "/.cache/quickshell/spotlight_emoji_usage.json"

    readonly property var dataFiles: [
        Quickshell.env("HOME") + "/.config/quickshell/assets/emoji-data/emoji.csv",
        Quickshell.env("HOME") + "/.config/quickshell/assets/emoji-data/math.csv"
    ]

    // ── STATE ─────────────────────────────────────────────────────────────────
    property var  emojiDb: []
    property bool ready:   false

    // ── LOADER ────────────────────────────────────────────────────────────────
    Process {
        id: loader
        command: ["python3", "-c", `
import os, json, re

usage_file = os.path.expanduser('${root.usageFile}')
usage = {}
try:
    if os.path.exists(usage_file):
        with open(usage_file, 'r') as f: usage = json.load(f)
except: pass

DATA_FILES = [${root.dataFiles.map(f => `os.path.expanduser('${f}')`).join(", ")}]

data = []
for filepath in DATA_FILES:
    if not os.path.exists(filepath): continue
    with open(filepath, 'r', encoding='utf-8') as f:
        for line in f:
            line = line.strip()
            if not line: continue
            parts = line.split(maxsplit=1)
            symbol = parts[0].strip()
            desc   = parts[1] if len(parts) > 1 else symbol
            desc   = re.sub(r'<[^>]+>', '', desc)
            desc   = re.sub(r'[\\r\\n]+', ' ', desc).strip()
            desc   = ' '.join(desc.split())
            if symbol:
                data.append({"symbol": symbol, "desc": desc, "usage": usage.get(symbol, 0)})

data.sort(key=lambda x: x['desc'].lower())
print(json.dumps(data))
        `]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.emojiDb = JSON.parse(text)
                    root.ready   = true
                } catch (e) { console.warn("EmojiEngine: parse error:", e) }
            }
        }
    }

    Component.onCompleted: loader.running = true

    // ── SEARCH ────────────────────────────────────────────────────────────────
    // Matches each search term against word-start in the description OR the symbol itself.
    function search(query, limit) {
        if (!ready) return []
        const terms = query.trim().toLowerCase().split(/\s+/).filter(t => t.length > 0)
        
        const matched = root.emojiDb.filter(item => {
            if (!item.symbol) return false
            if (terms.length === 0) return true
            const words  = item.desc.toLowerCase().split(/\s+/)
            const symLow = item.symbol.toLowerCase()
            return terms.every(t => words.some(w => w.startsWith(t)) || symLow.includes(t))
        })

        let used = matched.filter(e => e.usage > 0).sort((a, b) => b.usage - a.usage)
        used = used.slice(0, 10)

        const rest = matched.filter(e => !used.includes(e))

        let results = []
        const mapEmoji = (item) => ({ name: item.desc, iconText: item.symbol, action: item.symbol, type: "emoji" })

        if (used.length > 0) {
            results = results.concat(used.map(mapEmoji))
            if (rest.length > 0) {
                results.push({ name: "---", iconText: "", action: "", type: "divider" })
            }
        }

        if (rest.length > 0) {
            results = results.concat(rest.slice(0, limit).map(mapEmoji))
        }

        return results.slice(0, limit)
    }

    // ── USAGE TRACKING ────────────────────────────────────────────────────────
    function trackUsage(symbol) {
        Quickshell.execDetached([
            "python3", "-c",
            "import sys,os,json; f=os.path.expanduser('~/.cache/quickshell/spotlight_emoji_usage.json'); " +
            "os.makedirs(os.path.dirname(f),exist_ok=True); " +
            "d=json.load(open(f)) if os.path.exists(f) else {}; " +
            "d[sys.argv[1]]=d.get(sys.argv[1],0)+1; json.dump(d,open(f,'w'))",
            symbol
        ])

        // Update the counter
        for (let i = 0; i < root.emojiDb.length; i++) {
            if (root.emojiDb[i].symbol === symbol) {
                root.emojiDb[i].usage = (root.emojiDb[i].usage || 0) + 1
                break
            }
        }
    }
}
