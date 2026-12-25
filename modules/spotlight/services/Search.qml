import QtQuick
import "../../../services" as Svc

// Search — Spotlight's query router. Owns every engine, turns the query (plus the
// active prefix mode) into result buckets and flattens them into `model`, with a
// divider between sections. Async engines (calc, translate, processes, web) and
// late-loading ones (emoji, clipboard, windows) re-render when their data arrives.

Item {
    id: root

    required property var commands
    property string mode:   ""      // active prefix mode ("" = global search)
    property bool   active: false   // Spotlight is visible

    signal rendered(bool keep)      // `model` was rebuilt; the view resets its selection,
                                    // or keeps it (`keep`) after a background update

    // ── STATE ─────────────────────────────────────────────────────────────────
    property string lastQuery:         ""
    property bool   isWeatherMode:     false
    property bool   isGifMode:         false
    property bool   isTimerMode:       false
    property bool   isStopwatchMode:   false
    property bool   isAlarmMode:       false
    property bool   isSkinToneMode:    false
    property string activeEmojiAction: ""

    property string transSource:               "pl"
    property string transTarget:               "en"
    property bool   transTargetManuallyChanged: false
    property string lastTransMode:             ""

    property alias model:   resultsModel
    property alias apps:    appEngine
    property alias emoji:   emojiEngine
    property alias windows: windowEngine
    property alias gif:     gifEngine
    property alias webApps: webAppEngine
    property alias claude:  claudeEngine

    ListModel { id: resultsModel }

    // ── RESULT BUCKETS ────────────────────────────────────────────────────────
    property var currentApps:      []
    property var currentEmojis:    []
    property var currentClip:      []
    property var currentWindows:   []
    property var currentPower:     []
    property var currentTools:     []
    property var currentProcesses: []
    property var currentSsh:       []
    property var currentClaude:    []
    property var currentHelp:      []
    property var currentCalc:      null
    property var currentTranslate: null
    property var currentWeb:       []

    // ── ENGINES ───────────────────────────────────────────────────────────────
    AppEngine { id: appEngine }

    EmojiEngine {
        id: emojiEngine
        onReadyChanged: if (ready) root.filterAll(root.lastQuery, true)
    }

    ClipboardEngine {
        id: clipboardEngine
        onReadyChanged: if (ready) root.filterAll(root.lastQuery, true)
    }

    CalcEngine {
        id: calcEngine
        onResultReady: (res) => { root.currentCalc = res; root.renderList(true) }
    }

    TranslateEngine {
        id: translateEngine
        onResultReady: (res) => { root.currentTranslate = res; root.renderList(true) }
    }

    ProcessEngine {
        id: processEngine
        onResultsReady: (res) => { root.currentProcesses = res; root.renderList(true) }
    }

    WindowEngine {
        id: windowEngine
        // Only when windows open or close: titles change all the time (terminal
        // spinners) and re-rendering on each would keep resetting the selection
        onSignatureChanged: if (root.active) root.filterAll(root.lastQuery, true)
    }

    WebSearchEngine {
        id: webSearchEngine
        onResultsUpdated: (items) => {
            if (root.mode === root.commands.cmdWeb) {
                root.currentWeb = items
                root.renderList(true)
            }
        }
    }

    GifEngine   { id: gifEngine }
    PowerEngine { id: powerEngine }
    ToolEngine  { id: toolEngine }
    WebAppEngine { id: webAppEngine }
    SshEngine   { id: sshEngine }

    ClaudeEngine {
        id: claudeEngine
        onLoaded: if (root.active) root.filterAll(root.lastQuery, true)
    }

    // ── LIFECYCLE ─────────────────────────────────────────────────────────────
    // Fresh data each time Spotlight opens
    function prepare() {
        windowEngine.refresh()
        webSearchEngine.refresh()
        claudeEngine.refresh()
        root.reset()
    }

    // On entering the mode rather than on open, so typing the prefix by hand gets
    // fresh ids too: cliphist re-ids an entry each time it is restored
    onModeChanged: if (mode === commands.cmdClip) clipboardEngine.refresh()

    function reset() {
        root.isSkinToneMode             = false
        root.isWeatherMode              = false
        root.isGifMode                  = false
        root.isTimerMode                = false
        root.isStopwatchMode            = false
        root.isAlarmMode                = false
        root.transTargetManuallyChanged = false
        root.lastTransMode              = ""
    }

    function clear() {
        root.reset()
        resultsModel.clear()
    }

    // ── TRANSLATION LANGUAGES ─────────────────────────────────────────────────
    function setSource(code) {
        root.transSource = code
        root.transTargetManuallyChanged = true
        root.filterAll(root.lastQuery)
    }

    function setTarget(code) {
        root.transTarget = code
        root.transTargetManuallyChanged = true
        root.filterAll(root.lastQuery)
    }

    function swapLanguages() {
        root.transTargetManuallyChanged = true
        if (root.transSource === "auto") {
            root.transSource = root.transTarget
            root.transTarget = root.transTarget === "en" ? "pl" : "en"
        } else {
            const tmp        = root.transSource
            root.transSource = root.transTarget
            root.transTarget = tmp
        }
        root.filterAll(root.lastQuery)
    }

    // ── SKIN TONES ────────────────────────────────────────────────────────────
    function supportsSkinTone(desc) {
        const d = desc.toLowerCase()
        if (root.commands.skinToneBlacklist.some(w => d.includes(w))) return false
        return root.commands.skinToneWhitelist.some(w => new RegExp("\\b" + w + "\\b").test(d))
    }

    // `item` is a row of `model`, so copy its fields before clearing the model
    function openSkinToneMenu(item) {
        const name   = item.name
        const action = item.action
        root.isSkinToneMode    = true
        root.activeEmojiAction = action
        resultsModel.clear()
        for (const tone of root.commands.skinTones) {
            resultsModel.append({
                "name":       name + " (" + tone.name + ")",
                "iconSource": "",
                "iconText":   action + tone.suffix,
                "action":     action + tone.suffix,
                "type":       "emoji_tone",
                "desc":       "",
                "workspace":  ""
            })
        }
        root.rendered(false)
    }

    // ── QUERY ─────────────────────────────────────────────────────────────────
    function filterAll(query, keep) {
        root.lastQuery = query
        if (root.isSkinToneMode) return

        const cmd  = root.commands
        const q    = query.trim()
        const mode = root.mode

        if (q.length === 0 || !(mode === cmd.cmdTrans || mode === cmd.cmdDef)) {
            root.transTargetManuallyChanged = false
            root.lastTransMode = ""
        }

        root.currentApps      = []; root.currentEmojis    = []; root.currentClip       = []; root.currentWindows = []
        root.currentPower     = []; root.currentProcesses = []; root.currentSsh        = []; root.currentHelp    = []
        root.currentClaude    = []
        root.currentTools     = []
        root.currentWeb       = []; root.currentCalc      = null; root.currentTranslate = null

        if (mode === cmd.cmdWeather) { root.isWeatherMode = true; Svc.Weather.refresh(); return }
        root.isWeatherMode = false

        // The sticker grid replaces the list; stale rows would still take the selection
        if (mode === cmd.cmdGif) {
            if (!root.isGifMode) { gifEngine.reset(); resultsModel.clear() }
            root.isGifMode = true
            gifEngine.request(q)
            return
        }
        root.isGifMode = false

        // The timer, stopwatch and alarm views replace the list and read the query themselves
        root.isTimerMode     = mode === cmd.cmdTimer
        root.isStopwatchMode = mode === cmd.cmdSw
        root.isAlarmMode     = mode === cmd.cmdAlarm
        if (root.isTimerMode || root.isStopwatchMode || root.isAlarmMode) { resultsModel.clear(); return }

        if (mode === "") {
            if (q.length > 0) {
                root.currentPower   = powerEngine.search(q,     cmd.globalLimits.power,   false)
                root.currentTools   = toolEngine.search(q,      cmd.globalLimits.tools,   false)
                root.currentSsh     = sshEngine.search(q,       cmd.globalLimits.ssh)
                // Like Spotlight on Windows: the latest conversations under "claude";
                // "claude qs" offers Claude in matching folders and their conversations
                const lq = q.toLowerCase()
                if (lq.startsWith("claude ") && lq.substring(7).trim() !== "") {
                    const dirs = claudeEngine.folders(lq.substring(7), 3)
                    root.currentClaude = claudeEngine.app(q).concat(dirs, claudeEngine.search(lq.substring(7), cmd.globalLimits.claude,
                                                                         dirs.length > 0 ? dirs[0].action : ""))
                } else {
                    root.currentClaude = claudeEngine.app(q).concat(lq === "claude"
                                         ? claudeEngine.search("", cmd.globalLimits.claude) : [])
                }
                root.currentWindows = windowEngine.search(q,    cmd.globalLimits.windows)
                root.currentApps    = appEngine.search(q,       cmd.globalLimits.apps)
                root.currentEmojis  = emojiEngine.search(q,     cmd.globalLimits.emojis)
                root.currentWeb     = webSearchEngine.search(q, false)
                calcEngine.evaluate(q)
            } else {
                root.currentApps    = appEngine.search("",   cmd.globalLimits.appsEmpty)
                root.currentWindows = windowEngine.search("", 0)
            }
        } else {
            const MAX = 9999
            if      (mode === "calc"      && q.length > 0) { calcEngine.evaluate(q, true); return }
            else if (mode === cmd.cmdSsh)                     root.currentSsh       = sshEngine.search(q, MAX)
            else if (mode === cmd.cmdResume)                  root.currentClaude    = claudeEngine.search(q, MAX)
            else if (mode === cmd.cmdPower)                   root.currentPower     = powerEngine.search(q, MAX, true)
            else if (mode === cmd.cmdTools)                   root.currentTools     = toolEngine.search(q, MAX, true)
            else if (mode === cmd.cmdWebApp)                  root.currentTools     = webAppEngine.search(q)
            else if (mode === cmd.cmdEmoji)                   root.currentEmojis    = emojiEngine.search(q, MAX)
            else if (mode === cmd.cmdApp)                     root.currentApps      = appEngine.search(q, MAX)
            else if (mode === cmd.cmdClip)                    root.currentClip      = clipboardEngine.search(q, MAX)
            else if (mode === cmd.cmdWin)                     root.currentWindows   = windowEngine.search(q, MAX)
            else if (mode === cmd.cmdWeb  && q.length > 0)    root.currentWeb       = webSearchEngine.search(q, true)
            else if (mode === cmd.cmdKill)                    { processEngine.search(q); return }
            else if (mode === cmd.cmdDef  && q.length > 0) {
                if (root.lastTransMode !== "dict" && !root.transTargetManuallyChanged) {
                    root.transSource = "en"; root.transTarget = "pl"; root.lastTransMode = "dict"
                }
                translateEngine.translate(q, root.transSource, root.transTarget, true)
                return
            }
            else if (mode === cmd.cmdHelp) {
                const hq = q.toLowerCase()
                root.currentHelp = hq
                    ? cmd.helpItems.filter(h => h.name.toLowerCase().includes(hq) || h.desc.toLowerCase().includes(hq))
                    : cmd.helpItems
            }
            else if (mode === cmd.cmdTrans && q.length > 0) {
                if (root.lastTransMode !== "brief" && !root.transTargetManuallyChanged) {
                    root.transSource = "pl"; root.transTarget = "en"; root.lastTransMode = "brief"
                }
                translateEngine.translate(q, root.transSource, root.transTarget, false)
                return
            }
        }

        root.renderList(keep)
    }

    // ── RENDER ────────────────────────────────────────────────────────────────
    // Rows are collected first and appended in one go, so the list updates once per key
    function renderList(keep) {
        const rows = []
        let hasItems = false

        function divider() {
            if (hasItems) rows.push({ "name": "---", "iconSource": "", "iconText": "", "action": "", "type": "divider", "desc": "", "workspace": "" })
        }

        function addSection(arr, mapper) {
            if (!arr || arr.length === 0) return
            divider()
            for (const item of arr) rows.push(mapper(item))
            hasItems = true
        }

        if (root.currentCalc) {
            rows.push({ "name": root.currentCalc.name, "iconSource": "", "iconText": "", "action": root.currentCalc.action, "type": "calc", "desc": "", "workspace": "" })
            hasItems = true
        }
        if (root.currentTranslate) {
            divider()
            rows.push({ "name": root.currentTranslate.name, "iconSource": "", "iconText": "", "action": root.currentTranslate.action, "type": root.currentTranslate.type, "desc": "", "workspace": "" })
            hasItems = true
        }

        addSection(root.currentHelp,      h  => ({ "name": h.name,  "iconSource": "",           "iconText": h.iconText,  "action": h.action,  "type": "help",  "desc": h.desc,  "workspace": ""          }))
        addSection(root.currentTools,     t  => ({ "name": t.name,  "iconSource": "",           "iconText": t.iconText,  "action": t.action,  "type": t.type,  "desc": "",      "workspace": ""          }))
        addSection(root.currentPower,     p  => ({ "name": p.name,  "iconSource": "",           "iconText": p.iconText,  "action": p.action,  "type": p.type,  "desc": "",      "workspace": ""          }))
        addSection(root.currentProcesses, pr => ({ "name": pr.name, "iconSource": "",           "iconText": pr.iconText, "action": pr.action, "type": pr.type, "desc": pr.desc, "workspace": ""          }))
        addSection(root.currentSsh,       s  => ({ "name": s.name,  "iconSource": "",           "iconText": s.iconText,  "action": s.action,  "type": s.type,  "desc": s.desc,  "workspace": ""          }))
        addSection(root.currentClaude,    c  => ({ "name": c.name,  "iconSource": "",           "iconText": c.iconText,  "action": c.action,  "type": c.type,  "desc": c.desc,  "workspace": ""          }))
        addSection(root.currentWindows,   w  => ({ "name": w.name,  "iconSource": "",           "iconText": w.iconText,  "action": w.action,  "type": w.type,  "desc": "",      "workspace": w.workspace }))
        addSection(root.currentClip,      c  => ({ "name": c.name,  "iconSource": c.iconSource, "iconText": c.iconText,  "action": c.action,  "type": c.type,  "desc": "",      "workspace": ""          }))
        addSection(root.currentApps,      a  => ({ "name": a.name,  "iconSource": a.icon,       "iconText": "",          "action": a.exec,    "type": "app",   "desc": "",      "workspace": ""          }))
        addSection(root.currentEmojis,    e  => ({ "name": e.name,  "iconSource": "",           "iconText": e.iconText,  "action": e.action,  "type": e.type,  "desc": "",      "workspace": ""          }))
        addSection(root.currentWeb,       w  => ({ "name": w.name,  "iconSource": "",           "iconText": w.iconText,  "action": w.action,  "type": w.type,  "desc": w.desc || "", "workspace": ""     }))

        resultsModel.clear()
        if (rows.length > 0) resultsModel.append(rows)
        root.rendered(keep === true)
    }
}
