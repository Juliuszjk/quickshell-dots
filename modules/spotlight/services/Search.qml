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

    property bool   frozen: false   // a row is being edited: keep the model as it is

    signal rendered(bool keep)      // `model` was rebuilt; the view resets its selection,
                                    // or keeps it (`keep`) after a background update

    // ── STATE ─────────────────────────────────────────────────────────────────
    property string lastQuery:         ""
    property bool   isSkinToneMode:    false
    property string activeEmojiAction: ""

    // Modes with a view of their own in place of the list
    readonly property bool isWeatherMode:   mode === commands.cmdWeather
    readonly property bool isGifMode:       mode === commands.cmdGif
    readonly property bool isTimerMode:     mode === commands.cmdTimer
    readonly property bool isStopwatchMode: mode === commands.cmdSw
    readonly property bool isAlarmMode:     mode === commands.cmdAlarm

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
        onEmojiDbChanged: root.filterAll(root.lastQuery, true)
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
    onModeChanged: {
        if (mode === commands.cmdClip) clipboardEngine.refresh()
        else if (mode === commands.cmdGif) gifEngine.reset()
    }

    function reset() {
        root.isSkinToneMode             = false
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
            resultsModel.append(root._row({
                name:     name + " (" + tone.name + ")",
                iconText: action + tone.suffix,
                action:   action + tone.suffix,
                type:     "emoji_tone"
            }))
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

        if (mode === cmd.cmdWeather) { Svc.Weather.refresh(); return }
        // The views below replace the list; stale rows would still take the selection
        if (mode === cmd.cmdGif) { resultsModel.clear(); gifEngine.request(q); return }
        // These read the query themselves
        if (mode === cmd.cmdTimer || mode === cmd.cmdSw || mode === cmd.cmdAlarm) { resultsModel.clear(); return }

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
    // Every row has every role: a ListModel takes its roles from the first row
    function _row(item) {
        return {
            name:       item.name,
            iconSource: item.iconSource ?? "",
            iconText:   item.iconText   ?? "",
            action:     item.action     ?? "",
            type:       item.type ?? "help",
            desc:       item.desc       ?? "",
            workspace:  item.workspace  ?? "",
            pinned:     item.pinned     ?? false
        }
    }

    // Rows are collected first and appended in one go, so the list updates once per key
    function renderList(keep) {
        if (root.frozen) return
        const rows = []
        for (const section of [root.currentCalc ? [root.currentCalc] : [], root.currentTranslate ? [root.currentTranslate] : [],
                               root.currentHelp, root.currentTools, root.currentPower, root.currentProcesses, root.currentSsh,
                               root.currentClaude, root.currentWindows, root.currentClip, root.currentApps, root.currentEmojis,
                               root.currentWeb]) {
            if (section.length === 0) continue
            if (rows.length > 0) rows.push(root._row({ name: "---", type: "divider" }))
            for (const item of section) rows.push(root._row(item))
        }

        resultsModel.clear()
        if (rows.length > 0) resultsModel.append(rows)
        root.rendered(keep === true)
    }
}
