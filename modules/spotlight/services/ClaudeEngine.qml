import QtQuick
import Quickshell.Io
import Quickshell
import "../../../utils"

// ClaudeEngine — Claude Code for Spotlight: a "Claude Code" row that opens it in a
// terminal in ~/Documents/Projects, and the conversations of every folder from
// ~/.claude/projects, pinned ones first, then newest first, each resumed in its own folder.

Item {
    id: root

    signal loaded()

    readonly property string home:        Quickshell.env("HOME")
    readonly property string projectsDir: home + "/Documents/Projects"
    readonly property string appIcon:     Icons.forApp("claude", "󰚩", true)  // own font: draw with Icons.fontFor
    readonly property string chatIcon:    "󰭹"
    readonly property string pinIcon:     "󰐃"
    readonly property string script:      Quickshell.shellDir + "/scripts/claude-sessions"
    readonly property string pinsFile:    (Quickshell.env("XDG_STATE_HOME") || root.home + "/.local/state") + "/quickshell/claude-pins.json"

    // ── STATE ─────────────────────────────────────────────────────────────────
    property var sessions: []   // { id, title, dir, time (s), file }
    property var pins:     []   // ids of the pinned ones

    // ── LOADER ────────────────────────────────────────────────────────────────
    Process {
        id: loader
        command: [root.script, "list"]

        stdout: StdioCollector {
            onStreamFinished: {
                if (text === "") return  // stopped by rename()
                try   { root.sessions = JSON.parse(text); root.loaded() }
                catch (e) { console.warn("ClaudeEngine: parse error:", e) }
            }
        }
    }

    // ── PINS AND TITLES ───────────────────────────────────────────────────────
    FileView {
        id: pinsView
        path:        root.pinsFile
        printErrors: false
        onLoaded: {
            try   { root.pins = JSON.parse(text()) || [] }
            catch (e) { root.pins = [] }
        }
    }

    function togglePin(id) {
        root.pins = root.pins.includes(id) ? root.pins.filter(p => p !== id) : root.pins.concat([id])
        pinsView.setText(JSON.stringify(root.pins))
    }

    Process {
        id: renamer
        onExited: (code) => {
            if (code !== 0)
                Quickshell.execDetached(["notify-send", "-a", "Spotlight", "-t", "3000", "Could not rename", "The conversation keeps its old title"])
            loader.running = true
        }
    }

    // Shown at once; a listing under way would bring the old title back, so it starts over
    function rename(id, title) {
        const s = root.sessions.find(s => s.id === id)
        if (!s || renamer.running) return
        loader.running  = false
        root.sessions   = root.sessions.map(o => o === s ? Object.assign({}, s, { title: title }) : o)
        renamer.command = [root.script, "rename", s.file, title]
        renamer.running = true
    }

    // ── FOLDERS ───────────────────────────────────────────────────────────────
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
    function ago(t) { return Dates.agoLabel(new Date(t * 1000)) }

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
        const pinned = s => root.pins.includes(s.id)
        for (const s of root.sessions.filter(pinned).concat(root.sessions.filter(s => !pinned(s)))) {
            if (res.length >= limit) break
            const folder = root.folderName(s.dir)
            const hay = (s.title + " " + folder).toLowerCase()
            if (s.dir !== dir && !words.every(w => hay.includes(w))) continue
            res.push({ name: s.title, iconText: pinned(s) ? root.pinIcon : root.chatIcon, desc: folder + ", " + root.ago(s.time),
                       action: s.dir + "\n" + s.id, type: "claude", pinned: pinned(s) })
        }
        return res
    }

    // The conversation id in a row's `action`, "" for a folder
    function sessionId(action) { return action.split("\n")[1] ?? "" }

    // `action` is a folder, with a conversation id on a second line to resume it
    function launch(action) {
        const nl  = action.indexOf("\n")
        const dir = nl < 0 ? action : action.substring(0, nl)
        const cmd = ["env", "-u", "MALLOC_CONF", "kitty", "--directory", dir, "claude"]  // see AppEngine.launch
        Quickshell.execDetached(nl < 0 ? cmd : cmd.concat(["--resume", action.substring(nl + 1)]))
    }
}
