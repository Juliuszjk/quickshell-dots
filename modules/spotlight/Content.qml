import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import "../../theme.js" as Theme
import "./services" as Svc
import "../../services" as Services
import "./utils" as SpotlightUtil

// Main Spotlight UI — search field, results, engines, and filtering logic.
Item {
    id: root

    required property var spotlight
    required property int cardWidth
    required property int cardVerticalOffset

    anchors.fill: parent

    SpotlightUtil.Commands { id: commands }
    SpotlightUtil.Icons { id: icons; commands: commands }
    SpotlightUtil.Actions { id: actions; spotlight: root.spotlight }

    // ── UI STATE ──────────────────────────────────────────────────────────────
    property int    selectedIndex:      0
    property bool   blockMouse:           false
    property bool   isSkinToneMode:       false
    property bool   isWeatherMode:        false
    property string activeMode:           ""
    property string activePrefix:         ""
    property string activeEmojiAction:    ""
    property string activeEmojiName:      ""

    Timer { id: mouseBlockTimer; interval: 300; onTriggered: root.blockMouse = false }

    property bool isMouseActive: false
    property real sleepX: -1
    property real sleepY: -1

    HoverHandler {
        id: globalMouseTracker

        onPointChanged: {
            let px = point.position.x
            let py = point.position.y

            if (root.sleepX === -1) {
                root.sleepX = px
                root.sleepY = py
                return
            }

            if (!root.isMouseActive) {
                if (Math.abs(px - root.sleepX) > 2 || Math.abs(py - root.sleepY) > 2)
                    root.isMouseActive = true
                else
                    return
            }

            if (!root.blockMouse) {
                let pos = resultsList.contentItem.mapFromItem(null, px, py)
                let idx = resultsList.indexAt(pos.x, pos.y)

                if (idx >= 0 && idx < resultsModel.count) {
                    if (resultsModel.get(idx).type !== "divider")
                        root.selectedIndex = idx
                }
            }
        }
    }

    // ── RESULT BUCKETS ────────────────────────────────────────────────────────
    property var currentApps:      []
    property var currentEmojis:    []
    property var currentClip:      []
    property var currentWindows:   []
    property var currentPower:     []
    property var currentProcesses: []
    property var currentSsh:       []
    property var currentHelp:      []
    property var currentCalc:      null
    property var currentTranslate: null
    property var currentWeb:       []

    property string transSource:               "pl"
    property string transTarget:               "en"
    property bool   transTargetManuallyChanged: false
    property string lastTransMode:             ""

    // ── SERVICES ──────────────────────────────────────────────────────────────
    Svc.AppEngine {
        id: appEngine
    }

    Svc.EmojiEngine {
        id: emojiEngine
        onReadyChanged: if (ready) root.filterAll(inputField.text)
    }

    Svc.ClipboardEngine {
        id: clipboardEngine
        onReadyChanged: if (ready) root.filterAll(inputField.text)
    }

    Svc.CalcEngine {
        id: calcEngine
        onResultReady: (res) => { root.currentCalc = res; root.renderList() }
    }

    Svc.TranslateEngine {
        id: translateEngine
        onResultReady: (res) => { root.currentTranslate = res; root.renderList() }
    }

    Svc.ProcessEngine {
        id: processEngine
        onResultsReady: (res) => { root.currentProcesses = res; root.renderList() }
    }

    Svc.WindowEngine {
        id: windowEngine
        onWindowsChanged: if (spotlight.visible) root.filterAll(inputField.text)
    }

    Svc.WebSearchEngine {
        id: webSearchEngine
        onResultsUpdated: (items) => {
            if (root.activeMode === commands.cmdWeb) {
                root.currentWeb = items
                root.renderList()
            }
        }
    }
    Svc.PowerEngine     { id: powerEngine }
    Svc.SshEngine       { id: sshEngine }
    Svc.WeatherEngine   { id: weatherEngine }

    // ── SHOW / HIDE ───────────────────────────────────────────────────────────
    function show(mode) {
        spotlight.visible = true
        windowEngine.refresh()
        webSearchEngine.refresh()

        root.isMouseActive = false
        root.sleepX = -1
        root.sleepY = -1

        root.activeMode                 = ""
        root.activePrefix               = ""
        root.isSkinToneMode             = false
        root.isWeatherMode              = false
        root.transTargetManuallyChanged = false
        root.lastTransMode              = ""

        if (mode === "clipboard") {
            clipboardEngine.refresh()
            inputField.text = ""
            Qt.callLater(() => {
                inputField.text = commands.cmdClip + "/"
                inputField.forceActiveFocus()
            })
        } else {
            inputField.text = ""
            filterAll("")
            inputField.forceActiveFocus()
        }
    }

    function hide() {
        spotlight.visible    = false
        inputField.text      = ""
        root.activeMode      = ""
        root.activePrefix    = ""
        root.isSkinToneMode  = false
        root.isWeatherMode   = false
        resultsModel.clear()
        root.selectedIndex   = 0
    }

    MouseArea { anchors.fill: parent; onClicked: root.hide() }

    Rectangle {
        id: searchBox
        width:  root.cardWidth
        height: Math.min(820, layout.implicitHeight + 20)
        anchors.centerIn:             parent
        anchors.verticalCenterOffset: root.cardVerticalOffset
        color:        Theme.bgCard
        radius:       Theme.radiusOuter
        border.width: 1
        border.color: Theme.border
        clip: true

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowBlur: 1.0
            shadowColor: Qt.rgba(0, 0, 0, 0.6)
            shadowVerticalOffset: 14
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
        }

        ColumnLayout {
            id: layout
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 12 }
            spacing: 12

            Rectangle {
                Layout.fillWidth:       true
                Layout.preferredHeight: 64
                color:        Theme.bgItem
                radius:       Theme.radiusInner
                border.width: 1
                border.color: inputField.activeFocus ? Theme.accent : "transparent"
                Behavior on border.color { ColorAnimation { duration: 150 } }

                RowLayout {
                    anchors { fill: parent; margins: 16 }
                    spacing: 16

                    Label {
                        text:           icons.forMode(root.activeMode)
                        font.family:    Theme.iconFont
                        font.pixelSize: 22
                        color:          root.activeMode !== "" ? Theme.accentBlue : Theme.fgMuted
                    }

                    TextInput {
                        id:                inputField
                        Layout.fillWidth:  true
                        color:             Theme.fgMain
                        font.family:       Theme.textFont
                        font.pixelSize:    22
                        verticalAlignment: TextInput.AlignVCenter
                        clip:              true

                        Keys.onPressed: (e) => {
                            switch (e.key) {
                            case Qt.Key_Tab:
                                if (root.activeMode === commands.cmdTrans || root.activeMode === commands.cmdDef) {
                                    langBar.swapRequested()
                                    e.accepted = true
                                }
                                break
                            case Qt.Key_Backspace:
                                if (text.length === 0 && root.activeMode !== "") {
                                    text = root.activePrefix.slice(0, -1)
                                    root.activeMode   = ""
                                    root.activePrefix = ""
                                    root.filterAll(text)
                                    e.accepted = true
                                }
                                break
                            case Qt.Key_Down:   root.moveSelection(1);  e.accepted = true; break
                            case Qt.Key_Up:     root.moveSelection(-1); e.accepted = true; break
                            case Qt.Key_Return:
                            case Qt.Key_Enter:  root.launchSelected();  e.accepted = true; break
                            case Qt.Key_Escape: root.hide();            e.accepted = true; break
                            }
                        }

                        onTextChanged: {
                            root.isMouseActive = false
                            root.sleepX = -1
                            root.sleepY = -1

                            if (root.isSkinToneMode) root.isSkinToneMode = false

                            if (root.activeMode === "") {
                                const t = text
                                let m = "", p = "", payload = ""

                                if      (t === "=")          { m = "calc"; p = "=";  payload = "" }
                                else if (t.startsWith("= ")) { m = "calc"; p = "= "; payload = t.substring(2) }
                                else if (t === "?")          { m = commands.cmdWeb; p = "?";  payload = "" }
                                else if (t.startsWith("? ")) { m = commands.cmdWeb; p = "? "; payload = t.substring(2) }
                                else {
                                    for (const c of commands.allCmds) {
                                        const slash  = "/" + c
                                        const slashS = "/" + c + " "
                                        const back   = c + "/"
                                        if      (t === slash)          { m = c; p = slash;  payload = "";                         break }
                                        else if (t.startsWith(slashS)) { m = c; p = slashS; payload = t.substring(slashS.length); break }
                                        else if (t.startsWith(back))   { m = c; p = back;   payload = t.substring(back.length);   break }
                                    }
                                }

                                if (m !== "") {
                                    root.activeMode   = m
                                    root.activePrefix = p
                                    Qt.callLater(() => { inputField.text = payload })
                                    return
                                }
                            }

                            root.filterAll(text)
                        }
                    }
                }
            }

            LanguageBar {
                id: langBar
                visible:    root.activeMode === commands.cmdTrans || root.activeMode === commands.cmdDef
                sourceLang: root.transSource
                targetLang: root.transTarget

                onSourceChanged: (code) => {
                    root.transSource = code
                    root.transTargetManuallyChanged = true
                    root.filterAll(inputField.text)
                }
                onTargetChanged: (code) => {
                    root.transTarget = code
                    root.transTargetManuallyChanged = true
                    root.filterAll(inputField.text)
                }
                onSwapRequested: {
                    root.transTargetManuallyChanged = true
                    if (root.transSource === "auto") {
                        root.transSource = root.transTarget
                        root.transTarget = root.transTarget === "en" ? "pl" : "en"
                    } else {
                        const tmp        = root.transSource
                        root.transSource = root.transTarget
                        root.transTarget = tmp
                    }
                    root.filterAll(inputField.text)
                }
            }

            WeatherView {
                id:      weatherView
                visible: root.isWeatherMode
                Layout.fillWidth: true
                engine:  weatherEngine
            }

            ListView {
                id:      resultsList
                visible: !root.isWeatherMode
                Layout.fillWidth:       true
                Layout.preferredHeight: Math.min(contentHeight, 500)
                model:          ListModel { id: resultsModel }
                spacing:        4
                clip:           true
                boundsBehavior: Flickable.StopAtBounds
                reuseItems:     false

                delegate: ResultDelegate {
                    selectedIndex: root.selectedIndex
                    onClickedItem: (idx) => { root.selectedIndex = idx; root.launchSelected() }
                    onHoveredItem: (idx) => {
                        if (!root.blockMouse && root.isMouseActive) root.selectedIndex = idx
                    }
                }
            }
        }
    }

    function moveSelection(step) {
        root.blockMouse = true
        mouseBlockTimer.restart()
        let idx = root.selectedIndex + step
        while (idx >= 0 && idx < resultsModel.count) {
            if (resultsModel.get(idx).type !== "divider") {
                root.selectedIndex = idx
                resultsList.positionViewAtIndex(idx, ListView.Contain)
                return
            }
            idx += step
        }
    }

    function supportsSkinTone(desc) {
        const d = desc.toLowerCase()
        if (commands.skinToneBlacklist.some(w => d.includes(w))) return false
        return commands.skinToneWhitelist.some(w => new RegExp("\\b" + w + "\\b").test(d))
    }

    function openSkinToneMenu(item) {
        root.isSkinToneMode    = true
        root.activeEmojiAction = item.action
        root.activeEmojiName   = item.name
        resultsModel.clear()
        root.selectedIndex = 0
        for (const tone of commands.skinTones) {
            resultsModel.append({
                "name":       root.activeEmojiName + " (" + tone.name + ")",
                "iconSource": "",
                "iconText":   root.activeEmojiAction + tone.suffix,
                "action":     root.activeEmojiAction + tone.suffix,
                "type":       "emoji_tone",
                "desc":       "",
                "workspace":  ""
            })
        }
    }

    function filterAll(query) {
        if (root.isSkinToneMode) return

        const q    = query.trim()
        const mode = root.activeMode

        if (q.length === 0 || !(mode === commands.cmdTrans || mode === commands.cmdDef)) {
            root.transTargetManuallyChanged = false
            root.lastTransMode = ""
        }

        root.currentApps      = []; root.currentEmojis    = []; root.currentClip       = []; root.currentWindows = []
        root.currentPower     = []; root.currentProcesses = []; root.currentSsh        = []; root.currentHelp    = []
        root.currentWeb       = []; root.currentCalc      = null; root.currentTranslate = null

        if (mode === commands.cmdWeather) { root.isWeatherMode = true; weatherEngine.refresh(); return }
        root.isWeatherMode = false

        if (mode === "") {
            if (q.length > 0) {
                root.currentPower   = powerEngine.search(q,     commands.globalLimits.power,   false)
                root.currentSsh     = sshEngine.search(q,       commands.globalLimits.ssh)
                root.currentWindows = windowEngine.search(q,    commands.globalLimits.windows)
                root.currentApps    = appEngine.search(q,       commands.globalLimits.apps)
                root.currentEmojis  = emojiEngine.search(q,     commands.globalLimits.emojis)
                root.currentWeb     = webSearchEngine.search(q, false)
                calcEngine.evaluate(q)
            } else {
                root.currentApps    = appEngine.search("",   commands.globalLimits.appsEmpty)
                root.currentWindows = windowEngine.search("", 0)
            }
        } else {
            const MAX = 9999
            if      (mode === "calc"   && q.length > 0) { calcEngine.evaluate(q); return }
            else if (mode === commands.cmdSsh)                     root.currentSsh       = sshEngine.search(q, MAX)
            else if (mode === commands.cmdPower)                   root.currentPower     = powerEngine.search(q, MAX, true)
            else if (mode === commands.cmdEmoji)                   root.currentEmojis    = emojiEngine.search(q, MAX)
            else if (mode === commands.cmdApp)                     root.currentApps      = appEngine.search(q, MAX)
            else if (mode === commands.cmdClip)                    root.currentClip      = clipboardEngine.search(q, MAX)
            else if (mode === commands.cmdWin)                     root.currentWindows   = windowEngine.search(q, MAX)
            else if (mode === commands.cmdWeb   && q.length > 0)   root.currentWeb       = webSearchEngine.search(q, true)
            else if (mode === commands.cmdKill)                    { processEngine.search(q); return }
            else if (mode === commands.cmdDef   && q.length > 0) {
                if (root.lastTransMode !== "dict" && !root.transTargetManuallyChanged) {
                    root.transSource = "en"; root.transTarget = "pl"; root.lastTransMode = "dict"
                }
                translateEngine.translate(q, root.transSource, root.transTarget, true)
                return
            }
            else if (mode === commands.cmdHelp) {
                const hq = q.toLowerCase()
                root.currentHelp = hq
                    ? commands.helpItems.filter(h => h.name.toLowerCase().includes(hq) || h.desc.toLowerCase().includes(hq))
                    : commands.helpItems
            }
            else if (mode === commands.cmdTrans && q.length > 0) {
                if (root.lastTransMode !== "brief" && !root.transTargetManuallyChanged) {
                    root.transSource = "pl"; root.transTarget = "en"; root.lastTransMode = "brief"
                }
                translateEngine.translate(q, root.transSource, root.transTarget, false)
                return
            }
        }

        renderList()
    }

    function renderList() {
        resultsModel.clear()
        let hasItems = false

        function divider() {
            if (hasItems) resultsModel.append({ "name": "---", "iconSource": "", "iconText": "", "action": "", "type": "divider", "desc": "", "workspace": "" })
        }

        function addSection(arr, mapper) {
            if (!arr || arr.length === 0) return
            divider()
            for (const item of arr) resultsModel.append(mapper(item))
            hasItems = true
        }

        if (root.currentCalc) {
            resultsModel.append({ "name": root.currentCalc.name, "iconSource": "", "iconText": "", "action": root.currentCalc.action, "type": "calc", "desc": "", "workspace": "" })
            hasItems = true
        }
        if (root.currentTranslate) {
            divider()
            resultsModel.append({ "name": root.currentTranslate.name, "iconSource": "", "iconText": "", "action": root.currentTranslate.action, "type": root.currentTranslate.type, "desc": "", "workspace": "" })
            hasItems = true
        }

        addSection(root.currentHelp,      h  => ({ "name": h.name,  "iconSource": "",           "iconText": h.iconText,  "action": h.action,  "type": "help",  "desc": h.desc,  "workspace": ""          }))
        addSection(root.currentPower,     p  => ({ "name": p.name,  "iconSource": "",           "iconText": p.iconText,  "action": p.action,  "type": p.type,  "desc": "",      "workspace": ""          }))
        addSection(root.currentProcesses, pr => ({ "name": pr.name, "iconSource": "",           "iconText": pr.iconText, "action": pr.action, "type": pr.type, "desc": pr.desc, "workspace": ""          }))
        addSection(root.currentSsh,       s  => ({ "name": s.name,  "iconSource": "",           "iconText": s.iconText,  "action": s.action,  "type": s.type,  "desc": s.desc,  "workspace": ""          }))
        addSection(root.currentWindows,   w  => ({ "name": w.name,  "iconSource": w.icon,       "iconText": w.iconText,  "action": w.action,  "type": w.type,  "desc": "",      "workspace": w.workspace }))
        addSection(root.currentClip,      c  => ({ "name": c.name,  "iconSource": c.iconSource, "iconText": c.iconText,  "action": c.action,  "type": c.type,  "desc": "",      "workspace": ""          }))
        addSection(root.currentApps,      a  => ({ "name": a.name,  "iconSource": a.icon,       "iconText": "",          "action": a.exec,    "type": "app",   "desc": "",      "workspace": ""          }))
        addSection(root.currentEmojis,    e  => ({ "name": e.name,  "iconSource": "",           "iconText": e.iconText,  "action": e.action,  "type": e.type,  "desc": "",      "workspace": ""          }))
        addSection(root.currentWeb,       w  => ({ "name": w.name,  "iconSource": "",           "iconText": w.iconText,  "action": w.action,  "type": w.type,  "desc": w.desc || "", "workspace": ""     }))

        root.selectedIndex = 0
        if (resultsModel.count > 0 && resultsModel.get(0).type === "divider") root.moveSelection(1)
    }

    function launchSelected() {
        if (resultsModel.count === 0 || root.selectedIndex < 0) return
        const item = resultsModel.get(root.selectedIndex)
        if (item.type === "divider") return

        switch (item.type) {
        case "help":
            root.activeMode = ""
            root.activePrefix = ""
            inputField.text = item.action
            inputField.cursorPosition = inputField.text.length
            return

        case "calc":
        case "translate":
        case "translate_dict":
            actions.copyToClipboard(item.action, "Copied to clipboard")
            break

        case "clip_text":
        case "clip_image":
            actions.execAndNotify(["bash", "-c", "cliphist list | grep -m1 '^" + item.action + "\t' | cliphist decode | wl-copy"], "Clipboard Restored", "Item copied to your clipboard")
            break

        case "ssh":
            actions.execAndNotify(["kitty", "--class", "ssh-float", "-e", "ssh", item.action])
            break

        case "window": {
            const focusCmd = "hyprctl dispatch \"hl.dsp.focus({ window = '" + item.action + "' })\""
            const closeSpecialCmd =
                "[ -n \"$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .specialWorkspace.name')\" ] && " +
                "{ hyprctl dispatch \"hl.dsp.togglespecialworkspace('')\"; sleep 0.05; }; "

            const isSpecial = item.workspace.startsWith("special:")
            actions.execAndNotify(["bash", "-c", isSpecial ? focusCmd : closeSpecialCmd + focusCmd])
            break
        }

        case "process":
            actions.execAndNotify(["bash", "-c", item.action], "Process Killed", item.name)
            break

        case "app":
            appEngine.trackUsage(item.name)
            appEngine.launch(item.action)
            hide()
            break

        case "web":
            actions.execAndNotify(["bash", "-c", item.action])
            break

        case "power":
            Services.PowerActions.run(item.action)
            hide()
            break

        case "emoji":
            if (!root.isSkinToneMode && supportsSkinTone(item.name)) { openSkinToneMenu(item); return }
            emojiEngine.trackUsage(item.action)
            actions.copyToClipboard(item.action, "Copied", item.action)
            break

        case "emoji_tone":
            emojiEngine.trackUsage(root.activeEmojiAction)
            actions.copyToClipboard(item.action, "Copied", item.action)
            break
        }
    }
}
