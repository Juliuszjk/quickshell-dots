pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import ".."
import "../../../components/controls"
import "../../../components/effects"
import "../../../components/widgets"
import "../../../services" as Svc
import "../../../utils"
import "../../../theme.js" as Theme

// UpdatesMenu — the updates pill's dropdown, hanging in the top-right corner
// (Svc.Updates): what wants a restart afterwards, the AUR and Flatpak packages,
// and the repository count, which unfolds in place into the full list (restart
// ones first). Update all morphs into a sudo password field; Enter starts the
// background update, and the field becomes its progress bar while the source
// rows tick off. An error slides a card in above the footer, with the old
// terminal update as the way out. The refresh button checks again.

BarDropdownMenu {
    id: root

    minMenuW:   360
    // Merged, it hangs in the top-right corner; with pills under its own pill
    alignRight: merged
    // It hangs over the other menus' places: one opening absorbs it, and
    // opening, it absorbs the one shown (the update itself runs on in Svc.Updates)
    sinks:      true
    absorbs:    true
    // In the corner the panel sits off to the right of the pill: time to get there
    closeDelay: alignRight ? 700 : 350
    resizing:   repoAnim.running || errAnim.running
    // The password field keeps the panel open and takes the keyboard
    canClose:      !root.asking
    wantsKeyboard: root.asking

    // The panel's spacing between its rows (tighter than gapCard), and where a
    // card's text starts: past its glyph column (16 px glyphs) and that spacing
    readonly property real gap:       8
    readonly property real cardTextX: Theme.padCard + 16 + gap

    property bool expanded: false
    Connections {
        target: root
        function onOpenChanged() {
            if (root.open) return
            root.expanded = false
            root.askAfterDismiss = false
            root.cancelAsk()
            if (Svc.Updates.phase === "done") Svc.Updates.dismiss()
        }
    }

    // ── RUN STATE ─────────────────────────────────────────────────────────────
    readonly property bool   showRun: Svc.Updates.active
    readonly property string phase:   Svc.Updates.phase
    readonly property bool   isDone:  phase === "done"
    readonly property bool   isError: phase === "error"
    readonly property var    run:     Svc.Updates.run
    // While a run is shown, its own snapshot; otherwise the latest check
    readonly property var    repoList: showRun ? run.repo    : Svc.Updates.repo
    readonly property var    aurList:  showRun ? run.aur     : Svc.Updates.aur
    readonly property var    flatList: showRun ? run.flatpak : Svc.Updates.flatpak
    readonly property var    restartList: showRun ? run.repo.filter(p => p.restart)
                                         : Svc.Updates.restart.length > 0 ? Svc.Updates.restart
                                         : Svc.Updates.restartDone
    readonly property int    runN:   Svc.Updates.runDone
    readonly property int    runTot: Svc.Updates.runTotal
    readonly property real   frac:   isDone ? 1 : runTot > 0 ? runN / runTot : 0

    // Has the run got to this source yet (its row fills and counts)
    function reached(src) {
        if (!showRun) return false
        if (isDone) return true
        const order = ["repo", "aur", "flatpak"]
        const at = isError ? run.errStage : (phase === "download" ? "repo" : phase)
        return order.indexOf(src) <= order.indexOf(at)
    }
    function aurStatus(name)  { return root.showRun ? (root.run.aurState[name]  ?? "wait") : "" }
    function flatStatus(name) { return root.showRun ? (root.run.flatState[name] ?? "wait") : "" }

    // ── PASSWORD ──────────────────────────────────────────────────────────────
    property bool asking:   false   // the button has become the password field
    property bool wrong:    false
    property string wrongMsg: ""
    property int  sentDots: 0       // dots kept while sudo checks (the text is gone)
    property bool askAfterDismiss: false  // a retry waits for the failed run to clear

    function beginAsk() {
        if (Svc.Updates.busy || Svc.Updates.inTerminal) return
        root.cancelClose()
        root.wrong  = false
        root.asking = true
        pwInput.forceActiveFocus()
    }
    // A retry is a one-off: cancelling it forgets what it would have skipped
    function cancelAsk() {
        if (root.asking) Svc.Updates.retryIgnore = []
        root.asking   = false
        root.wrong    = false
        root.sentDots = 0
        pwInput.text  = ""
    }
    // The password goes straight to the helper's stdin and leaves the field
    function submit() {
        if (pwInput.text === "" || Svc.Updates.busy) return
        root.sentDots = pwInput.text.length
        Svc.Updates.startUpdate(pwInput.text)
        pwInput.text = ""
    }
    Connections {
        target: Svc.Updates
        function onWrongPassword(message) {
            if (!root.asking) return
            root.sentDots = 0
            root.wrongMsg = message
            root.wrong    = true
            shakeAnim.restart()
            pwInput.forceActiveFocus()
        }
        function onActiveChanged() {
            if (Svc.Updates.active) { root.asking = false; root.sentDots = 0 }
            else if (root.askAfterDismiss) { root.askAfterDismiss = false; root.beginAsk() }
        }
    }

    // ── MOTION ────────────────────────────────────────────────────────────────
    // morph: Update all → field; fill: field → progress bar; errK: the error card
    property real morph: asking || showRun ? 1 : 0
    property real fill:  showRun ? 1 : 0
    property real errK:  isError ? 1 : 0
    Behavior on morph { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
    Behavior on fill  { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
    Behavior on errK  { NumberAnimation { id: errAnim; duration: 300; easing.type: Easing.OutCubic } }

    function ss(a, b, x) {
        const t = Math.max(0, Math.min(1, (x - a) / (b - a)))
        return t * t * (3 - 2 * t)
    }

    // Damped shake on a wrong password
    property real shakeT: 1
    readonly property real shakeX: shakeT < 1 ? 9 * Math.sin(shakeT * Math.PI * 6) * (1 - shakeT) * (1 - shakeT) : 0
    NumberAnimation { id: shakeAnim; target: root; property: "shakeT"; from: 0; to: 1; duration: 420 }

    // Spinners and the download stripe step on the shared Motion clock
    property real clock: 0
    readonly property bool ticking: root.isVisible && Svc.Updates.busy
    onTickingChanged: ticking ? Motion.acquire() : Motion.release()
    Component.onDestruction: if (ticking) Motion.release()
    Connections {
        target:  Motion
        enabled: root.ticking
        function onTick(dt) { root.clock += dt }
    }
    readonly property real spin: (clock * 360) % 360

    // ── TIME ──────────────────────────────────────────────────────────────────
    // "checked 12 min ago", refreshed while shown
    property date now: new Date()
    Timer {
        interval: 60000
        repeat:   true
        running:  root.isVisible
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }
    readonly property string checkedText: {
        if (Svc.Updates.checking) return qsTr("checking…")
        const t = Svc.Updates.checkedAt.getTime()
        if (isNaN(t)) return ""
        const m = Math.max(0, Math.floor((root.now.getTime() - t) / 60000))
        return m < 1 ? qsTr("checked just now") : m < 60 ? qsTr("checked %1 min ago").arg(m)
             : qsTr("checked %1 h ago").arg(Math.floor(m / 60))
    }

    // "old → new" with the part that changed in accent; just "→ new" when short
    // of room, and only the version for Flatpak (no old one)
    function versions(p, full) {
        const esc = s => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;")
        if (!p.from) return esc(p.to)
        let i = 0
        while (i < p.from.length && p.from[i] === p.to[i]) i++
        while (i > 0 && /[0-9a-z]/i.test(p.to[i - 1])) i--
        return (full ? esc(p.from) + "  →  " : "→  ")
             + `<font color="${Theme.fgMain}">${esc(p.to.slice(0, i))}</font>`
             + `<font color="${Theme.accent}"><b>${esc(p.to.slice(i))}</b></font>`
    }

    // ── COMPONENTS ────────────────────────────────────────────────────────────
    component SourceRow: Rectangle {
        id: src
        property string icon
        property string name
        property string sub
        property int    count
        property bool   expandable: false
        property bool   expanded:   false
        // During a run: how far it got (done of count), and whether it runs now
        property bool   reached: false
        property int    done:    0
        property bool   current: false
        readonly property bool complete: reached && count > 0 && done >= count
        readonly property bool counting: reached && count > 0 && !complete
        signal clicked()

        Layout.fillWidth: true
        implicitHeight:   Theme.itemH
        radius:           Theme.radiusInner
        color: current || (expandable && srcMouse.containsMouse) ? Theme.bgItemHover : Qt.alpha(Theme.bgItem, 0.55)
        Behavior on color { ColorAnimation { duration: 120 } }

        // Progress fill: cut straight at its edge, rounded with the row
        SmoothedValue {
            id: rowFill
            duration: 250
            target:   src.reached && src.count > 0 ? Math.min(1, src.done / src.count) : 0
        }
        Item {
            width:   src.width * rowFill.value * root.fill
            height:  src.height
            clip:    true
            visible: width > 0.5
            Rectangle {
                width:  src.width
                height: src.height
                radius: src.radius
                color:  Qt.alpha(Theme.accent, 0.16)
            }
        }

        Rectangle {
            id: tile
            x: (src.height - height) / 2; y: x
            width: 28; height: 28
            radius: src.radius - x
            color:  Theme.bgItem
            Text {
                anchors.centerIn: parent
                text:           src.icon
                color:          Theme.accent
                font.family:    Theme.iconFont
                font.pixelSize: 15
            }
        }
        Column {
            x: tile.x + tile.width + Theme.gapCard
            anchors.verticalCenter: parent.verticalCenter
            Text {
                text:           src.name
                color:          Theme.fgMain
                font.family:    Theme.textFont
                font.pixelSize: 13
                font.weight:    Font.DemiBold
            }
            Text {
                text:           src.sub
                color:          Theme.fgMuted
                font.family:    Theme.textFont
                font.pixelSize: 11
            }
        }
        Text {
            id: countText
            visible: !src.complete
            anchors.right:          src.expandable ? chevron.left : parent.right
            anchors.rightMargin:    src.expandable ? 6 : 12
            anchors.verticalCenter: parent.verticalCenter
            text:           src.counting ? src.done + "/" + src.count : src.count
            color:          Theme.accent
            font.family:    Theme.textFont
            font.pixelSize: src.counting ? 14 : 16
            font.weight:    Font.ExtraBold
            font.features:  { "tnum": 1 }
        }
        Text {
            visible: src.complete
            anchors.right:          countText.right
            anchors.verticalCenter: parent.verticalCenter
            text:           "󰄬"
            color:          Theme.accent
            font.family:    Theme.iconFont
            font.pixelSize: 17
        }
        Text {
            id: chevron
            visible: src.expandable
            anchors.right:          parent.right
            anchors.rightMargin:    10
            anchors.verticalCenter: parent.verticalCenter
            text:           src.expanded ? "󰅃" : "󰅀"
            color:          Theme.fgMuted
            font.family:    Theme.iconFont
            font.pixelSize: 15
        }
        MouseArea {
            id: srcMouse
            anchors.fill: parent
            enabled:      src.expandable
            hoverEnabled: true
            cursorShape:  Qt.PointingHandCursor
            onClicked:    src.clicked()
        }
    }

    // A small turning arc (AUR / Flatpak rows, the Enter key while sudo checks)
    component Spinner: CircularProgress {
        value:      0.75
        gapAngle:   0
        bgColour:   "transparent"
        rotation:   root.spin
    }

    // A list of packages, scrolling past `maxRows`; `status(name)` puts a
    // pending dot / spinner / check / red cross before each during a run
    component PkgList: Item {
        id: list
        property var model: []
        property int maxRows: 6
        property var status: null
        readonly property int rowH: 22
        readonly property real fullH: Math.min(model.length, maxRows) * rowH

        Layout.fillWidth: true
        implicitHeight:   fullH
        clip: true

        ListView {
            id: view
            width:  parent.width
            height: list.fullH
            model:  list.model
            interactive:    contentHeight > height
            boundsBehavior: Flickable.StopAtBounds

            delegate: Item {
                id: row
                required property var modelData
                readonly property bool   fits:  name.implicitWidth + fullVer.implicitWidth + 30 < width
                readonly property string state: list.status ? list.status(modelData.name) : ""

                width:  view.width
                height: list.rowH

                Rectangle {
                    visible: row.modelData.restart && row.state === ""
                    x: 4
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6; height: 6
                    radius: 3
                    color:  Theme.accentRed
                }
                // Run status, centred where the restart dot sits
                Rectangle {
                    visible: row.state === "wait"
                    x: 5
                    anchors.verticalCenter: parent.verticalCenter
                    width: 5; height: 5
                    radius: 2.5
                    color:  Theme.border
                }
                Spinner {
                    visible:   row.state === "run"
                    x: 2
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 11
                    thickness:    1.8
                }
                Text {
                    visible: row.state === "ok" || row.state === "bad"
                    x: 7 - width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    text:           row.state === "ok" ? "󰄬" : "󰅖"
                    color:          row.state === "ok" ? Theme.accent : Theme.accentRed
                    font.family:    Theme.iconFont
                    font.pixelSize: 12
                }
                Text {
                    id: name
                    x: 16
                    width: Math.min(implicitWidth, row.width - 16 - ver.implicitWidth - 14)
                    anchors.verticalCenter: parent.verticalCenter
                    text:           row.modelData.name
                    color:          Theme.fgMain
                    elide:          Text.ElideRight
                    font.family:    Theme.textFont
                    font.pixelSize: 12
                    font.weight:    row.modelData.restart ? Font.DemiBold : Font.Normal
                }
                Text {
                    id: fullVer
                    visible:        false
                    text:           root.versions(row.modelData, true)
                    textFormat:     Text.StyledText
                    font.family:    Theme.textFont
                    font.pixelSize: 11
                }
                Text {
                    id: ver
                    anchors.right:          parent.right
                    anchors.rightMargin:    8
                    anchors.verticalCenter: parent.verticalCenter
                    text:           root.versions(row.modelData, row.fits)
                    textFormat:     Text.StyledText
                    color:          Theme.fgMuted
                    font.family:    Theme.textFont
                    font.pixelSize: 11
                    font.features:  { "tnum": 1 }
                }
            }
        }

        // Scroll thumb, so a cut-off list reads as scrollable
        Rectangle {
            visible: view.interactive
            x:       parent.width - 4
            y:       view.visibleArea.yPosition * view.height
            width:   3
            height:  Math.max(16, view.visibleArea.heightRatio * view.height)
            radius:  1.5
            color:   Theme.border
        }
    }

    component FooterButton: Rectangle {
        id: btn
        property string icon
        property string label: ""
        property bool   filled: false
        property bool   active: true
        signal clicked()

        implicitHeight: Theme.itemH
        implicitWidth:  Theme.itemH
        radius:         height / 2
        color:          filled ? Theme.accent : (btnMouse.containsMouse && active ? Theme.bgItemHover : Theme.bgItem)
        opacity:        active ? 1 : 0.5
        scale:          btnMouse.pressed && active ? 0.97 : 1.0
        Behavior on color { ColorAnimation  { duration: 120 } }
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        // Hover state layer on the filled button
        Rectangle {
            anchors.fill: parent
            radius:  parent.radius
            visible: btn.filled
            color:   Qt.alpha(Theme.fgOnAccent, btnMouse.containsMouse && btn.active ? 0.10 : 0)
        }
        Row {
            anchors.centerIn: parent
            spacing: 8
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text:           btn.icon
                color:          btn.filled ? Theme.fgOnAccent : Theme.fgMain
                font.family:    Theme.iconFont
                font.pixelSize: 16
            }
            Text {
                visible: btn.label !== ""
                anchors.verticalCenter: parent.verticalCenter
                text:           btn.label
                color:          btn.filled ? Theme.fgOnAccent : Theme.fgMain
                font.family:    Theme.textFont
                font.pixelSize: 13
                font.weight:    Font.Bold
            }
        }
        MouseArea {
            id: btnMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape:  btn.active ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked:    if (btn.active) btn.clicked()
        }
    }

    // A switch holding packages back from the next run; the whole row toggles
    component SkipRow: Item {
        id: skip
        property string title
        property string sub
        property bool   checked: false
        signal toggled()

        Layout.fillWidth:       true
        Layout.preferredHeight: skipText.implicitHeight + root.gap

        Text {
            x: Theme.padCard
            anchors.verticalCenter: parent.verticalCenter
            text:           "󰒲"
            color:          skip.checked ? Theme.accent : Theme.fgMuted
            font.family:    Theme.iconFont
            font.pixelSize: 15
        }
        Column {
            id: skipText
            x:     root.cardTextX
            width: skipToggle.x - x - root.gap
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Text {
                text:           skip.title
                color:          Theme.fgMain
                font.family:    Theme.textFont
                font.pixelSize: 12
                font.weight:    Font.Bold
            }
            Text {
                width:          parent.width
                text:           skip.sub
                color:          Theme.fgMuted
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 11
            }
        }
        Toggle {
            id: skipToggle
            x:       parent.width - width - Theme.padCard
            anchors.verticalCenter: parent.verticalCenter
            compact: true
            checked: skip.checked
        }
        // Above the switch, so a click anywhere toggles exactly once
        MouseArea {
            anchors.fill: parent
            cursorShape:  Qt.PointingHandCursor
            onClicked:    skip.toggled()
        }
    }

    // "31 / 82" left and what runs right, over the progress bar
    component BarTexts: Item {
        id: bt
        property color mainColor
        property color subColor
        Text {
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            text: root.isDone ? qsTr("Done") : root.runN + " / " + root.runTot
            color:          bt.mainColor
            font.family:    Theme.textFont
            font.pixelSize: 13
            font.weight:    Font.ExtraBold
            font.features:  { "tnum": 1 }
        }
        Text {
            anchors.right:          parent.right
            anchors.rightMargin:    16
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, parent.width - 110)
            horizontalAlignment: Text.AlignRight
            text: root.isDone ? (Svc.Updates.restartNeeded ? qsTr("restart recommended") : "")
                              : Svc.Updates.current
            color:          bt.subColor
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 11
        }
    }

    // ── CONTENT ───────────────────────────────────────────────────────────────
    ColumnLayout {
        Layout.fillWidth:      true
        Layout.preferredWidth: root.minMenuW - 16
        spacing: 8

        // Header
        RowLayout {
            Layout.fillWidth:   true
            Layout.leftMargin:  6
            Layout.rightMargin: 6
            Layout.preferredHeight: 30
            spacing: 8
            Text {
                text:           "󰮯"
                color:          Theme.accent
                font.family:    Theme.iconFont
                font.pixelSize: 18
            }
            Text {
                text: root.isDone  ? qsTr("%1 updated").arg(root.runTot)
                    : root.isError ? qsTr("Stopped · %1 of %2").arg(root.runN).arg(root.runTot)
                    : root.showRun ? qsTr("Updating · %1 of %2").arg(root.runN).arg(root.runTot)
                    : Svc.Updates.total === 1 ? qsTr("1 update") : qsTr("%1 updates").arg(Svc.Updates.total)
                color:          root.isError ? Theme.accentRed : Theme.fgMain
                font.family:    Theme.textFont
                font.pixelSize: 16
                font.weight:    Font.ExtraBold
                font.features:  { "tnum": 1 }
                Layout.fillWidth: true
            }
            Text {
                text:           Svc.Updates.running ? qsTr("in the background") : root.checkedText
                color:          Theme.fgMuted
                font.family:    Theme.textFont
                font.pixelSize: 11
            }
        }

        // What wants a restart once updated
        Rectangle {
            visible: root.restartList.length > 0
            Layout.fillWidth: true
            implicitHeight:   restartText.implicitHeight + 2 * Theme.padCard
            radius:           Theme.radiusInner
            color:            Qt.alpha(Theme.accentRed, 0.10)

            Text {
                x: Theme.padCard
                anchors.verticalCenter: parent.verticalCenter
                text:           "󰜉"
                color:          Theme.accentRed
                font.family:    Theme.iconFont
                font.pixelSize: 15
            }
            Column {
                id: restartText
                x: root.cardTextX
                width: parent.width - x - Theme.padCard
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                Text {
                    text:           qsTr("Restart recommended")
                    color:          Theme.accentRed
                    font.family:    Theme.textFont
                    font.pixelSize: 12
                    font.weight:    Font.Bold
                }
                Text {
                    width:          parent.width
                    text:           root.restartList.map(p => p.name).join(" · ")
                    color:          Theme.fgMuted
                    elide:          Text.ElideRight
                    font.family:    Theme.textFont
                    font.pixelSize: 11
                }
            }
        }

        SkipRow {
            visible: !root.showRun && Svc.Updates.kernelPkgs.length > 0
            title:   qsTr("Postpone kernel & drivers")
            sub:     Svc.Updates.kernelPkgs.map(p => p.name).join(" · ")
            checked: Svc.Updates.skipKernel
            onToggled: Svc.Updates.skipKernel = !Svc.Updates.skipKernel
        }
        SkipRow {
            visible: !root.showRun && Svc.Updates.retryIgnore.length > 0
            title:   qsTr("Skip what stopped the last update")
            sub:     Svc.Updates.retryIgnore.join(" · ")
            checked: true
            onToggled: Svc.Updates.retryIgnore = []
        }

        SourceRow {
            icon:    "󰏗"
            name:    "AUR"
            sub:     "yay"
            count:   root.aurList.length
            reached: root.reached("aur")
            done:    root.showRun ? root.run.aurN : 0
            current: root.phase === "aur"
        }
        PkgList {
            visible: root.aurList.length > 0
            model:   root.aurList
            status:  root.showRun ? root.aurStatus : null
        }

        SourceRow {
            icon:    "󰏖"
            name:    "Flatpak"
            sub:     "flathub"
            count:   root.flatList.length
            reached: root.reached("flatpak")
            done:    root.showRun ? root.run.flatN : 0
            current: root.phase === "flatpak"
        }
        PkgList {
            visible: root.flatList.length > 0
            model:   root.flatList
            maxRows: 4
            status:  root.showRun ? root.flatStatus : null
        }

        SourceRow {
            readonly property int restartN: root.repoList.filter(p => p.restart).length
            icon:       "󰣇"
            name:       qsTr("Repositories")
            sub:        restartN > 0 ? qsTr("pacman · %1 need a restart").arg(restartN) : "pacman"
            count:      root.repoList.length
            expandable: root.repoList.length > 0
            expanded:   root.expanded
            reached:    root.reached("repo")
            done:       root.showRun ? root.run.repoN : 0
            current:    root.phase === "repo" || root.phase === "download"
            onClicked:  root.expanded = !root.expanded
        }

        // The repository list unfolds in place; the panel grows with it
        Item {
            id: repoBox
            property real shownH: root.expanded ? repoList.fullH : 0
            Behavior on shownH { NumberAnimation { id: repoAnim; duration: 250; easing.type: Easing.OutCubic } }

            Layout.fillWidth:       true
            Layout.preferredHeight: shownH
            visible: shownH > 0.5
            clip:    true

            PkgList {
                id: repoList
                width:   parent.width
                model:   root.repoList
                maxRows: 9
            }
        }

        // ── FOOTER ────────────────────────────────────────────────────────────
        // Update all ↔ password field ↔ progress bar; on an error a red card
        // slides in above it (the panel grows by errGrow) and the footer turns
        // into Open in terminal + close
        Item {
            id: footer
            readonly property real errGrow: errCard.height + root.gap
            readonly property real fieldW:  width
            readonly property real btnW:    width - Theme.itemH - root.gap
            readonly property real ek:      root.ss(0.5, 1, root.morph) * (1 - root.fill)

            Layout.fillWidth:       true
            Layout.topMargin:       2
            Layout.preferredHeight: Theme.itemH + errGrow * root.errK

            // Error card
            Rectangle {
                id: errCard
                visible: root.errK > 0.01
                width:   parent.width
                height:  errText.implicitHeight + 2 * Theme.padCard
                y:       -8 * (1 - root.errK)
                radius:  Theme.radiusInner
                opacity: root.errK
                color:   Qt.alpha(Theme.accentRed, 0.10)

                Text {
                    x: Theme.padCard
                    anchors.verticalCenter: parent.verticalCenter
                    text:           "󰀨"
                    color:          Theme.accentRed
                    font.family:    Theme.iconFont
                    font.pixelSize: 16
                }
                Column {
                    id: errText
                    x: root.cardTextX
                    width: parent.width - x - Theme.padCard
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    Text {
                        width: parent.width
                        text: !root.run ? ""
                            : root.run.failed.length && root.run.errStage === "aur"
                                ? qsTr("%1 failed to build").arg(root.run.failed.join(", "))
                            : root.run.failed.length ? qsTr("%1 stopped pacman").arg(root.run.failed.join(", "))
                            : Svc.Updates.interrupted ? qsTr("Update interrupted")
                            : root.run.errStage === "repo"    ? qsTr("pacman stopped")
                            : root.run.errStage === "aur"     ? qsTr("yay stopped")
                            : root.run.errStage === "flatpak" ? qsTr("Flatpak update failed")
                            : qsTr("Update failed")
                        color:          Theme.accentRed
                        elide:          Text.ElideRight
                        font.family:    Theme.textFont
                        font.pixelSize: 12
                        font.weight:    Font.Bold
                    }
                    Text {
                        width: parent.width
                        text: qsTr("%1 of %2 installed").arg(root.runN).arg(root.runTot)
                              + (Svc.Updates.errorText ? " · " + Svc.Updates.errorText : "")
                        color:          Theme.fgMuted
                        elide:          Text.ElideRight
                        font.family:    Theme.textFont
                        font.pixelSize: 11
                    }
                }
            }

            // Footer after an error
            RowLayout {
                visible: root.errK > 0.01
                y:       footer.errGrow
                width:   parent.width
                opacity: root.errK
                spacing: root.gap
                // Retry without what it stopped on: back to the password field
                FooterButton {
                    readonly property bool canSkip: !!root.run && root.run.failed.length > 0
                                                    && !Svc.Updates.interrupted
                    visible: canSkip
                    Layout.fillWidth: true
                    filled:  true
                    icon:    "󰒭"
                    label:   root.run && root.run.failed.length === 1
                             ? qsTr("Skip %1").arg(root.run.failed[0]) : qsTr("Skip these")
                    onClicked: root.askAfterDismiss = Svc.Updates.retryWithout()
                }
                FooterButton {
                    readonly property bool wide: !(root.run && root.run.failed.length > 0
                                                   && !Svc.Updates.interrupted)
                    Layout.fillWidth: wide
                    filled:  wide
                    icon:    "󰆍"
                    label:   wide ? qsTr("Open in terminal") : ""
                    onClicked: { Svc.Updates.openTerminal(); root.requestClose() }
                }
                FooterButton {
                    icon: "󰅖"
                    onClicked: Svc.Updates.dismiss()
                }
            }

            // Update all → password field → progress bar
            Item {
                id: mainFooter
                y:       footer.errGrow * root.errK
                width:   parent.width
                height:  Theme.itemH
                opacity: 1 - root.errK
                visible: opacity > 0.01
                enabled: root.errK < 0.5

                FooterButton {
                    x:       parent.width - width + 18 * root.morph
                    opacity: 1 - root.morph
                    visible: opacity > 0.01
                    icon:    "󰑐"
                    active:  !Svc.Updates.checking && !Svc.Updates.busy && root.morph < 0.5
                    onClicked: Svc.Updates.check()
                }

                Item {
                    id: shaker
                    x:      root.shakeX
                    width:  parent.width
                    height: Theme.itemH

                    // The track: accent button, then the field's outlined pill
                    Rectangle {
                        id: track
                        width:  footer.btnW + (footer.fieldW - footer.btnW) * root.morph
                        height: Theme.itemH
                        radius: height / 2
                        color:  Qt.tint(Theme.accent, Qt.alpha(Theme.bgItem, root.morph))
                        border.width: 1.5 * root.ss(0.5, 1, root.morph) * (1 - root.fill)
                        border.color: root.wrong ? Theme.accentRed : Theme.accent
                        scale:  btnMouse.pressed && root.morph === 0 ? 0.97 : 1.0
                        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                        Rectangle {
                            anchors.fill: parent
                            radius:  parent.radius
                            opacity: 1 - root.morph
                            color:   Qt.alpha(Theme.fgOnAccent, btnMouse.containsMouse && track.updateAllActive ? 0.10 : 0)
                        }
                        readonly property bool updateAllActive: !Svc.Updates.busy && !Svc.Updates.inTerminal
                                                                && Svc.Updates.total > 0
                        MouseArea {
                            id: btnMouse
                            anchors.fill: parent
                            enabled:      root.morph < 0.5 && !root.showRun
                            hoverEnabled: true
                            cursorShape:  track.updateAllActive ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked:    if (track.updateAllActive) root.beginAsk()
                        }
                    }

                    // Update all
                    Row {
                        anchors.centerIn: track
                        spacing: 8
                        opacity: (1 - root.ss(0, 0.45, root.morph)) * (track.updateAllActive ? 1 : 0.5)
                        visible: root.morph < 0.45
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text:           "󰮯"
                            color:          Theme.fgOnAccent
                            font.family:    Theme.iconFont
                            font.pixelSize: 16
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text:           qsTr("Update all")
                            color:          Theme.fgOnAccent
                            font.family:    Theme.textFont
                            font.pixelSize: 13
                            font.weight:    Font.Bold
                        }
                    }

                    // The password field
                    Item {
                        id: field
                        anchors.fill: track
                        opacity: root.ss(0.45, 1, root.morph) * (1 - root.ss(0, 0.6, root.fill))
                        visible: opacity > 0.01
                        readonly property int dots: Svc.Updates.authing ? root.sentDots : pwInput.text.length

                        // Takes the keys; the dots below show what was typed
                        TextInput {
                            id: pwInput
                            width:    1
                            height:   1
                            opacity:  0
                            echoMode: TextInput.Password
                            readOnly: Svc.Updates.authing
                            onTextChanged: if (text.length > 0) root.wrong = false
                            onAccepted:    root.submit()
                            Keys.onEscapePressed: { root.cancelAsk(); root.requestClose() }
                        }

                        Text {
                            x: 16
                            anchors.verticalCenter: parent.verticalCenter
                            text:           "󰌾"
                            color:          Theme.fgMuted
                            font.family:    Theme.iconFont
                            font.pixelSize: 15
                        }
                        Text {
                            x: 38
                            anchors.verticalCenter: parent.verticalCenter
                            visible:        field.dots === 0
                            text:           root.wrong ? root.wrongMsg : qsTr("Password for sudo")
                            color:          root.wrong ? Theme.accentRed : Theme.fgMuted
                            font.family:    Theme.textFont
                            font.pixelSize: 13
                            font.weight:    root.wrong ? Font.DemiBold : Font.Normal
                        }
                        Row {
                            id: dotRow
                            x: 40
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 5
                            Repeater {
                                // As many as fit before the Enter key
                                model: Math.max(0, Math.min(field.dots, Math.floor((field.width - 40 - 52) / 13)))
                                Rectangle { width: 8; height: 8; radius: 4; color: Theme.fgMain }
                            }
                        }
                        Rectangle {
                            id: caret
                            property bool blink: true
                            x: field.dots > 0 ? dotRow.x + dotRow.width + 4 : 38
                            anchors.verticalCenter: parent.verticalCenter
                            width:   1.5
                            height:  18
                            color:   Theme.accent
                            visible: blink && root.asking && !Svc.Updates.authing && !(root.wrong && field.dots === 0)
                            Timer {
                                interval: 530
                                repeat:   true
                                running:  root.asking && root.isVisible
                                onRunningChanged: caret.blink = true
                                onTriggered: caret.blink = !caret.blink
                            }
                        }
                    }

                    // Round Enter key
                    Rectangle {
                        x:       footer.fieldW - width - (track.height - height) / 2
                        anchors.verticalCenter: track.verticalCenter
                        width:   track.height - 8
                        height:  width
                        radius:  height / 2
                        scale:   Math.max(0.001, footer.ek)
                        opacity: footer.ek
                        visible: footer.ek > 0.01
                        color:   root.wrong ? Theme.accentRed : Theme.accent

                        Text {
                            anchors.centerIn: parent
                            visible:        !Svc.Updates.authing
                            text:           "󰌑"
                            color:          Theme.fgOnAccent
                            font.family:    Theme.iconFont
                            font.pixelSize: 16
                        }
                        Spinner {
                            anchors.centerIn: parent
                            visible:      Svc.Updates.authing
                            implicitSize: 16
                            thickness:    2
                            fgColour:     Theme.fgOnAccent
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape:  Qt.PointingHandCursor
                            onClicked:    root.submit()
                        }
                    }

                    // Progress: the field fills with accent, the text flips to
                    // onAccent where the fill has passed
                    Item {
                        anchors.fill: track
                        opacity: root.fill
                        visible: opacity > 0.01

                        // Download: a band sweeping through while nothing counts yet
                        Item {
                            readonly property real span: parent.width + 90
                            x:       Math.max(0, ((root.clock * 320) % span) - 90)
                            width:   Math.min(parent.width, ((root.clock * 320) % span)) - x
                            height:  parent.height
                            clip:    true
                            visible: root.phase === "download"
                            Rectangle {
                                x:      -parent.x
                                width:  track.width
                                height: track.height
                                radius: track.radius
                                color:  Qt.alpha(Theme.accent, 0.30)
                            }
                        }

                        BarTexts {
                            anchors.fill: parent
                            mainColor: Theme.fgMain
                            subColor:  Theme.fgMuted
                        }

                        SmoothedValue { id: barFill; duration: 250; target: root.frac }
                        Item {
                            width:  parent.width * barFill.value
                            height: parent.height
                            clip:   true
                            Rectangle {
                                width:  track.width
                                height: track.height
                                radius: track.radius
                                color:  root.isError ? Theme.accentRed : Theme.accent
                            }
                            BarTexts {
                                width:     track.width
                                height:    track.height
                                mainColor: Theme.fgOnAccent
                                subColor:  Theme.fgOnAccent
                            }
                        }
                    }
                }
            }
        }
    }
}
