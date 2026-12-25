import QtQuick
import QtQuick.Layouts
import "../../theme.js" as Theme
import "../../utils"
import "./services" as Engines
import "./utils" as SpotlightUtil
import "./components/timers"

// Main Spotlight UI — the card with the search field, language bar, weather view
// and result list. It owns the prefix mode and the selection; the query routing
// lives in services/Search.qml and running a result in utils/Actions.qml.
Item {
    id: root

    required property var spotlight
    required property int cardWidth
    required property int cardVerticalOffset

    anchors.fill: parent

    SpotlightUtil.Commands { id: commands }
    SpotlightUtil.Actions  { id: actions; spotlight: root.spotlight; search: search }

    Engines.Search {
        id:       search
        commands: commands
        mode:     root.activeMode
        active:   root.spotlight.visible
        onRendered: (keep) => {
            // Background updates keep the selected row (looked up by its action)
            if (keep && root.selectedAction !== "") {
                for (let i = 0; i < model.count; i++) {
                    if (model.get(i).action === root.selectedAction) {
                        root.selectedIndex = i
                        resultsList.positionViewAtIndex(i, ListView.Contain)
                        root.syncSelectedAction()
                        return
                    }
                }
            }
            root.selectedIndex = 0
            if (model.count > 0 && model.get(0).type === "divider") root.moveSelection(1)
            root.syncSelectedAction()
        }
    }

    // ── UI STATE ──────────────────────────────────────────────────────────────
    property int    selectedIndex: 0
    property string selectedAction: ""   // action of the selected row, kept across re-renders
    property bool   blockMouse:    false
    property string activeMode:    ""
    property string activePrefix:  ""

    onSelectedIndexChanged: syncSelectedAction()

    // The rebuilt model can hold a different row at the same index
    function syncSelectedAction() {
        const i = root.selectedIndex
        const row    = i >= 0 && i < search.model.count ? search.model.get(i) : null
        const action = row ? row.action : ""
        if (action !== root.selectedAction) root.pickedAction = -1
        root.selectedAction  = action
        root.selectedSession = row && row.type === "claude" ? search.claude.sessionId(action) : ""
    }

    // ── CLAUDE CONVERSATIONS ──────────────────────────────────────────────────
    // Right picks a button beside the row ("Pin", "Rename"), Enter runs it; F2 renames
    property int  pickedAction: -1
    property bool renaming:     false   // the selected row's title is a text field

    property string selectedSession: ""   // id of the selected conversation, set with selectedAction

    function handleRowKey(e) {
        if (root.selectedSession === "") return false
        if (e.key === Qt.Key_F2) { root.beginRename(); return true }
        if (e.modifiers & ~Qt.KeypadModifier) return false
        const left  = e.key === Qt.Key_Left && root.pickedAction >= 0
        const right = e.key === Qt.Key_Right && inputField.input.cursorPosition === inputField.text.length
        if (!left && !right) return false
        // A button unfolding under a resting pointer would take the pick over
        root.blockMouse = true
        mouseBlockTimer.restart()
        root.pickedAction = left ? root.pickedAction - 1 : Math.min(root.pickedAction + 1, 1)
        return true
    }

    function runRowAction(button) {
        root.pickedAction = -1
        if (button === 1) { root.beginRename(); return }
        search.claude.togglePin(root.selectedSession)
        search.filterAll(search.lastQuery, true)
    }

    function beginRename() {
        root.pickedAction = -1
        search.frozen = true
        root.renaming = true
    }

    // An empty title leaves the old one
    function endRename(save) {
        const editor = resultsList.itemAtIndex(root.selectedIndex)?.editor
        const title  = save && editor ? editor.text.trim() : ""
        const old    = search.model.get(root.selectedIndex)?.name
        root.renaming = false
        search.frozen = false
        inputField.input.forceActiveFocus()
        if (title !== "" && title !== old) search.claude.rename(root.selectedSession, title)
        search.filterAll(search.lastQuery, true)
    }

    readonly property bool isTransMode: activeMode === commands.cmdTrans || activeMode === commands.cmdDef

    Timer { id: mouseBlockTimer; interval: 300; onTriggered: root.blockMouse = false }

    // A bare command word ("timer") enters its mode once typing pauses, so a
    // longer word ("timers") keeps searching apps. Enter skips the wait
    Timer { id: wordTimer; interval: 350; onTriggered: root.enterWordMode() }

    function enterWordMode() {
        wordTimer.stop()
        const w = root.activeMode === "" ? commands.wordCommand(inputField.text) : null
        if (!w) return false
        root.activeMode   = w.mode
        root.activePrefix = w.prefix
        inputField.text   = w.payload
        return true
    }

    // ── MOUSE ─────────────────────────────────────────────────────────────────
    // The pointer only selects rows after it really moves, so a cursor resting
    // over the list doesn't steal the selection when Spotlight opens.
    property bool isMouseActive: false
    property real sleepX: -1
    property real sleepY: -1

    function sleepMouse() {
        root.isMouseActive = false
        root.sleepX = -1
        root.sleepY = -1
    }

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

            if (!root.blockMouse && !root.renaming) {
                let pos = resultsList.contentItem.mapFromItem(null, px, py)
                let idx = resultsList.indexAt(pos.x, pos.y)

                if (idx >= 0 && idx < search.model.count) {
                    if (search.model.get(idx).type !== "divider")
                        root.selectedIndex = idx
                }
            }
        }
    }

    // ── SHOW / HIDE ───────────────────────────────────────────────────────────
    function show(mode) {
        if (root.renaming) root.endRename(false)
        spotlight.visible = true
        root.sleepMouse()
        root.activeMode   = ""
        root.activePrefix = ""
        search.prepare()

        const prefixed = { clipboard: commands.cmdClip, gif: commands.cmdGif,
                           timer: commands.cmdTimer, stopwatch: commands.cmdSw, alarm: commands.cmdAlarm }
        if (prefixed[mode]) {
            inputField.text = ""
            Qt.callLater(() => {
                inputField.text = prefixed[mode] + "/"
                inputField.input.forceActiveFocus()
            })
        } else {
            inputField.text = ""
            search.filterAll("")
            inputField.input.forceActiveFocus()
        }
    }

    function hide() {
        if (root.renaming) root.endRename(false)
        root.pickedAction  = -1
        spotlight.visible  = false
        inputField.text    = ""
        root.activeMode    = ""
        root.activePrefix  = ""
        search.clear()
        root.selectedIndex = 0
    }

    MouseArea { anchors.fill: parent; onClicked: root.hide() }

    // ── CARD ──────────────────────────────────────────────────────────────────
    Rectangle {
        id: searchBox
        width:  root.cardWidth
        height: Math.min(820, layout.implicitHeight + 20)
        anchors.centerIn:             parent
        anchors.verticalCenterOffset: root.cardVerticalOffset
        color:        Colors.bg
        radius:       Theme.radiusOuter
        border.width: 1
        border.color: Theme.border
        clip: true


        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
        }

        ColumnLayout {
            id: layout
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 12 }
            spacing: 12

            SearchField {
                id:                     inputField
                Layout.fillWidth:       true
                Layout.preferredHeight: 64
                modeIcon:    commands.iconFor(root.activeMode)
                modeActive:  root.activeMode !== ""
                tabCaptures: root.isTransMode
                keyHandler:  search.isGifMode       ? gifView.handleKey
                           : search.isTimerMode     ? timerView.handleKey
                           : search.isStopwatchMode ? stopwatchView.handleKey
                           : search.isAlarmMode     ? alarmView.handleKey : root.handleRowKey

                onMoveRequested: (step) => root.moveSelection(step)
                onAccepted:      if (!root.enterWordMode()) root.launchSelected()
                onEscaped:       root.hide()
                onTabPressed:    langBar.swapRequested()

                // Backspace on an empty field leaves the mode and gives back its prefix
                onEmptyBackspace: {
                    text = root.activePrefix.slice(0, -1)
                    root.activeMode   = ""
                    root.activePrefix = ""
                    search.filterAll(text)
                }

                onEdited: (text) => {
                    root.sleepMouse()
                    root.pickedAction = -1
                    if (search.isSkinToneMode) search.isSkinToneMode = false

                    wordTimer.stop()
                    if (root.activeMode === "") {
                        if (commands.wordCommand(text)) wordTimer.start()
                        const p = commands.parsePrefix(text)
                        if (p) {
                            root.activeMode   = p.mode
                            root.activePrefix = p.prefix
                            Qt.callLater(() => { inputField.text = p.payload })
                            return
                        }
                    }

                    search.filterAll(text)
                }
            }

            LanguageBar {
                id: langBar
                visible:    root.isTransMode
                sourceLang: search.transSource
                targetLang: search.transTarget

                onSourceChanged: (code) => search.setSource(code)
                onTargetChanged: (code) => search.setTarget(code)
                onSwapRequested: search.swapLanguages()
            }

            WeatherView {
                id:      weatherView
                visible: search.isWeatherMode
                Layout.fillWidth: true
            }

            GifView {
                id:      gifView
                visible: search.isGifMode
                engine:  search.gif
                hoverSelect: root.isMouseActive && !root.blockMouse
                Layout.fillWidth: true

                onPicked: (s) => actions.pickGif(search.gif.fileUrl(s.gif_url), search.gif.usedUrl(s.id))
                onEditingFinished: inputField.input.forceActiveFocus()
                // A tile scrolled under a resting pointer would take the selection back
                onNavigated: { root.blockMouse = true; mouseBlockTimer.restart() }
            }

            TimerView {
                id:      timerView
                visible: search.isTimerMode
                query:   search.isTimerMode ? inputField.text : ""
                Layout.fillWidth: true
                onClearQuery: inputField.text = ""
            }

            StopwatchView {
                id:      stopwatchView
                visible: search.isStopwatchMode
                Layout.fillWidth: true
            }

            AlarmView {
                id:      alarmView
                visible: search.isAlarmMode
                query:   search.isAlarmMode ? inputField.text : ""
                Layout.fillWidth: true
                onClearQuery: inputField.text = ""
            }

            ListView {
                id:      resultsList
                visible: !search.isWeatherMode && !search.isGifMode && !search.isTimerMode && !search.isStopwatchMode
                         && !search.isAlarmMode
                Layout.fillWidth:       true
                Layout.preferredHeight: Math.min(contentHeight, 500)
                model:          search.model
                spacing:        4
                clip:           true
                boundsBehavior: Flickable.StopAtBounds
                reuseItems:     false
                interactive:    !root.renaming   // scrolled away, the edited row would be destroyed

                delegate: ResultDelegate {
                    selectedIndex: root.selectedIndex
                    pickedAction:  isSelected ? root.pickedAction : -1
                    editing:       isSelected && root.renaming
                    onClickedItem: (idx) => { root.pickedAction = -1; root.selectedIndex = idx; root.launchSelected() }
                    onHoveredItem: (idx) => {
                        if (!root.blockMouse && root.isMouseActive) root.selectedIndex = idx
                    }
                    onActionHovered: (button) => {
                        if (!root.blockMouse && root.isMouseActive) root.pickedAction = button
                    }
                    onActionTriggered: (button) => root.runRowAction(button)
                    onEditAccepted:    root.endRename(true)
                    onEditCancelled:   root.endRename(false)
                }
            }
        }
    }

    // A click beside the title being edited saves it and does nothing else
    MouseArea {
        anchors.fill: parent
        enabled: root.renaming
        onPressed: (e) => {
            const editor = resultsList.itemAtIndex(root.selectedIndex)?.editor
            if (editor && editor.contains(mapToItem(editor, e.x, e.y))) e.accepted = false
            else root.endRename(true)
        }
    }

    // ── SELECTION ─────────────────────────────────────────────────────────────
    function moveSelection(step) {
        root.blockMouse = true
        mouseBlockTimer.restart()
        let idx = root.selectedIndex + step
        while (idx >= 0 && idx < search.model.count) {
            if (search.model.get(idx).type !== "divider") {
                root.selectedIndex = idx
                resultsList.positionViewAtIndex(idx, ListView.Contain)
                return
            }
            idx += step
        }
    }

    function launchSelected() {
        if (search.model.count === 0 || root.selectedIndex < 0) return
        if (root.pickedAction >= 0) { root.runRowAction(root.pickedAction); return }
        const item = search.model.get(root.selectedIndex)
        if (item.type === "divider") return

        // Help entries type their command into the field
        if (item.type === "help") {
            root.activeMode   = ""
            root.activePrefix = ""
            inputField.text   = item.action
            inputField.input.cursorPosition = inputField.text.length
            return
        }

        // "Launch web app" has no URL yet: it opens the web app mode for one
        if (item.action === "webapp:") {
            root.activeMode   = commands.cmdWebApp
            root.activePrefix = commands.cmdWebApp + " "
            inputField.text   = ""
            search.filterAll("")
            return
        }

        // Emoji with skin-tone variants open the tone picker first
        if (item.type === "emoji" && !search.isSkinToneMode && search.supportsSkinTone(item.name)) {
            search.openSkinToneMenu(item)
            return
        }

        actions.run(item)
    }
}
