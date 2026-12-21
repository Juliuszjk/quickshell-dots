import QtQuick
import Quickshell.Io
import Quickshell
import "../../../utils"

// ClaudeEngine — Claude Code for Spotlight: a "Claude Code" row that opens it in a
// terminal in ~/Documents/Projects, and the conversations of every folder from
// ~/.claude/projects, newest first, each resumed in its own folder.

Item {
    id: root

    signal loaded()

    readonly property string home:        Quickshell.env("HOME")
    readonly property string projectsDir: home + "/Documents/Projects"
    readonly property string appIcon:     Icons.forApp("claude", "󰚩", true)  // own font: draw with Icons.fontFor
    readonly property string chatIcon:    "󰭹"

    // ── STATE ─────────────────────────────────────────────────────────────────
    property var sessions: []   // { id, title, dir, time (s) }

    // ── LOADER ────────────────────────────────────────────────────────────────
    // A conversation's folder is the first "cwd" in it; folders that no longer exist
    // and conversations without a prompt are left out
    Process {
        id: loader
        command: ["python3", "-I", "-c", `
import os, json, glob

def part(path, tail, size):
    with open(path, 'rb') as f:
        if tail:
            f.seek(0, 2)
            f.seek(max(0, f.tell() - size))
        return f.read(size).decode('utf-8', 'replace')

def last(text, kind, field):
    at = text.rfind('{"type":"' + kind + '"')
    if at < 0: return ''
    try: return json.loads(text[at:text.find('\\n', at) if '\\n' in text[at:] else None]).get(field) or ''
    except Exception: return ''

out = []
for path in glob.glob(os.path.expanduser('~/.claude/projects/*/*.jsonl')):
    try:
        head = part(path, False, 65536)
        at = head.find('"cwd":"')
        if at < 0: continue
        cwd = json.loads('{' + head[at:head.find('"', at + 7) + 1] + '}')['cwd']
        if not os.path.isdir(cwd): continue
        tail = part(path, True, 131072)
        title = last(tail, 'custom-title', 'customTitle') or last(tail, 'ai-title', 'aiTitle') \\
             or last(tail, 'last-prompt', 'lastPrompt')[:120]
        title = ''.join(c if c >= ' ' else ' ' for c in title).strip()
        if not title: continue
        out.append({'id': os.path.basename(path)[:-6], 'title': title, 'dir': cwd,
                    'time': int(os.path.getmtime(path))})
    except Exception:
        pass
out.sort(key=lambda s: -s['time'])
print(json.dumps(out))
        `]

        stdout: StdioCollector {
            onStreamFinished: {
                try   { root.sessions = JSON.parse(text); root.loaded() }
                catch (e) { console.warn("ClaudeEngine: parse error:", e) }
            }
        }
    }

    // zoxide's folders, most used first: "claude qs" opens Claude in one of them
    property var zoxideDirs: []

    Process {
        id: zoxide
        command: ["zoxide", "query", "--list"]
        stdout: StdioCollector {
            onStreamFinished: { root.zoxideDirs = text.split("\n").filter(d => d !== ""); root.loaded() }
        }
    }

    function refresh() {
        if (!loader.running) loader.running = true
        if (!zoxide.running) zoxide.running = true
    }

    // ── SEARCH ────────────────────────────────────────────────────────────────
    function ago(t) {
        const min = Math.max(0, Math.floor((Date.now() / 1000 - t) / 60))
        return min < 60 ? min + " min ago" : min < 1440 ? Math.floor(min / 60) + " h ago" : Math.floor(min / 1440) + " d ago"
    }

    function folderName(dir) { return dir === root.home ? "~" : dir.substring(dir.lastIndexOf("/") + 1) }

    // The app row, while the query can still be "claude" or "claude code"
    function app(query) {
        const q = query.trim().toLowerCase()
        if (q.length < 2 || !"claude code".startsWith(q)) return []
        return [{ name: "Claude Code", iconText: root.appIcon, desc: "Terminal in ~/Documents/Projects",
                  action: root.projectsDir, type: "claude" }]
    }

    // How well `dir` fits the words, like zoxide: they occur in the path in order, the last
    // one in the folder's own name (2). Failing that, the query's letters in order in the
    // folder's name, starting with its first one, so "qs" finds quickshell (1). Else 0
    function folderScore(dir, words) {
        const path = dir.toLowerCase()
        const name = path.substring(path.lastIndexOf("/") + 1)
        let at = 0
        for (const w of words) {
            const i = path.indexOf(w, at)
            if (i < 0) { at = -1; break }
            at = i + w.length
        }
        if (at >= 0 && name.includes(words[words.length - 1])) return 2
        const letters = words.join("")
        if (name[0] !== letters[0]) return 0
        let i = 0
        for (const ch of name) if (ch === letters[i]) i++
        return i === letters.length ? 1 : 0
    }

    // "Claude Code in <folder>" rows: zoxide's folders by use, then the ones with conversations
    function folders(query, limit) {
        const words = query.trim().toLowerCase().split(/\s+/).filter(w => w !== "")
        if (words.length === 0) return []
        const seen = new Set()
        const dirs = []
        for (const d of root.zoxideDirs.concat(root.sessions.map(s => s.dir))) {
            if (seen.has(d) || d === root.home) continue
            seen.add(d)
            const score = root.folderScore(d, words)
            if (score > 0) dirs.push({ dir: d, score: score, order: dirs.length })
        }
        dirs.sort((a, b) => b.score - a.score || a.order - b.order)
        return dirs.slice(0, limit).map(f => ({
            name: "Claude Code in " + root.folderName(f.dir), iconText: root.appIcon,
            desc: f.dir.startsWith(root.home + "/") ? "~" + f.dir.substring(root.home.length) : f.dir,
            action: f.dir, type: "claude" }))
    }

    // Conversations whose title or folder holds every word of the query, or that were held in `dir`
    function search(query, limit, dir) {
        const words = query.trim().toLowerCase().split(/\s+/).filter(w => w !== "")
        const res = []
        for (const s of root.sessions) {
            if (res.length >= limit) break
            const folder = root.folderName(s.dir)
            const hay = (s.title + " " + folder).toLowerCase()
            if (s.dir !== dir && !words.every(w => hay.includes(w))) continue
            res.push({ name: s.title, iconText: root.chatIcon, desc: folder + ", " + root.ago(s.time),
                       action: s.dir + "\n" + s.id, type: "claude" })
        }
        return res
    }

    // `action` is a folder, with a conversation id on a second line to resume it
    function launch(action) {
        const nl  = action.indexOf("\n")
        const dir = nl < 0 ? action : action.substring(0, nl)
        const cmd = ["env", "-u", "MALLOC_CONF", "kitty", "--directory", dir, "claude"]  // see AppEngine.launch
        Quickshell.execDetached(nl < 0 ? cmd : cmd.concat(["--resume", action.substring(nl + 1)]))
    }
}
