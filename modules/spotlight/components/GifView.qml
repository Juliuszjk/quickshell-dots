pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme
import "../../../utils"
import ".."

// GifView — Spotlight's /gif mode. A dense 6-column sticker grid (sections in one
// scroll, star badge on favourites) with a one-line tag footer; Ctrl+I swaps the footer
// for a detail panel (big preview, favourite, tag chips, stats) and narrows the grid to
// 4 columns. Only the selected sticker animates, or the panel preview while it is open.
// Keys come from the search field through handleKey(); the tag editor takes focus while
// editing and hands it back with editingFinished().

Item {
    id: root

    required property var engine
    property bool hoverSelect: false            // the pointer may move the selection (Content's sleeping mouse)

    property int  selected:  0
    property bool panelOpen: false              // kept across openings, like a view setting
    property bool editing:   false

    signal picked(var sticker)
    signal editingFinished()
    signal navigated()                          // arrow keys moved the selection (and maybe scrolled)

    readonly property var current: root.engine.sticker(root.engine.flat[root.selected] ?? null)

    // ── GEOMETRY ──────────────────────────────────────────────────────────────
    readonly property int cols:       panelOpen ? 4 : 6
    readonly property int gap:        6
    readonly property int pad:        4         // room for the selection outline around edge tiles
    readonly property int headerH:    26
    readonly property int sectionGap: 10
    readonly property int panelW:     216
    readonly property int bodyMax:    600 - (banner.visible ? banner.height + col.spacing : 0)
    readonly property real tileSize:  Math.floor((gridFlick.width - 2 * pad - (cols - 1) * gap) / cols)

    implicitHeight: col.implicitHeight

    function gridHeight(n) {
        const rows = Math.ceil(n / root.cols)
        return rows * root.tileSize + Math.max(0, rows - 1) * root.gap
    }

    // Top of tile `i` in the flickable's content, and whether it sits in its section's first row
    function tileTop(i) {
        let y = root.pad
        for (const s of root.engine.sections) {
            if (i < s.offset + s.items.length) {
                const row = Math.floor((i - s.offset) / root.cols)
                return { y: y + root.headerH + row * (root.tileSize + root.gap), firstRow: row === 0 }
            }
            y += root.headerH + root.gridHeight(s.items.length) + root.sectionGap
        }
        return { y: 0, firstRow: true }
    }

    function ensureVisible(i) {
        const t = root.tileTop(i)
        const f = gridFlick
        const top    = t.y - (t.firstRow ? root.headerH : root.pad)
        const bottom = t.y + root.tileSize + root.pad
        if (top < f.contentY)                 f.contentY = Math.max(0, top)
        else if (bottom > f.contentY + f.height) f.contentY = Math.min(bottom - f.height, Math.max(0, f.contentHeight - f.height))
    }

    function select(i) {
        if (i < 0 || i >= root.engine.flat.length) return
        root.selected = i
        root.ensureVisible(i)
    }

    // Up/Down go to the same column of the next row, across section breaks
    function moveVertical(dir) {
        const secs = root.engine.sections
        const i = root.selected
        const si = secs.findIndex(s => i < s.offset + s.items.length)
        if (si < 0) return
        const s    = secs[si]
        const l    = i - s.offset
        const c    = l % root.cols
        const row  = Math.floor(l / root.cols)
        const rows = Math.ceil(s.items.length / root.cols)
        if (dir > 0) {
            if (row + 1 < rows) root.select(s.offset + Math.min((row + 1) * root.cols + c, s.items.length - 1))
            else if (si + 1 < secs.length) root.select(secs[si + 1].offset + Math.min(c, secs[si + 1].items.length - 1))
        } else {
            if (row > 0) root.select(s.offset + (row - 1) * root.cols + c)
            else if (si > 0) {
                const p = secs[si - 1]
                const lastRow = (Math.ceil(p.items.length / root.cols) - 1) * root.cols
                root.select(p.offset + Math.min(lastRow + c, p.items.length - 1))
            }
        }
    }

    // ── ACTIONS ───────────────────────────────────────────────────────────────
    function pick() { if (root.current) root.picked(root.current) }

    function toggleFavorite(s) {
        s = s ?? root.current
        if (s) root.engine.setFavorite(s, !s.favorite)
    }

    function removeCurrent() {
        const s = root.current
        if (s) root.engine.remove(s, () => root.select(Math.min(root.selected, root.engine.flat.length - 1)))
    }

    function startEditing() { if (root.current) root.editing = true }

    function stopEditing() {
        root.editing = false
        root.editingFinished()
    }

    function addTag(text) {
        const t = text.trim().toLowerCase()
        const s = root.current
        if (!s || t === "" || s.tags.includes(t)) return
        root.engine.setTags(s, s.tags.concat([t]))
    }

    function removeTag(t) {
        const s = root.current
        if (s) root.engine.setTags(s, s.tags.filter(x => x !== t))
    }

    // Keys from the search field; true when used
    function handleKey(e) {
        const enter = e.key === Qt.Key_Return || e.key === Qt.Key_Enter
        if (root.engine.offline) {
            if (enter) root.engine.retry()
            return enter
        }
        // Until the new results are in, the selection points at a sticker that is no longer shown
        if (root.engine.pending && (enter || (e.modifiers & Qt.ControlModifier)
                                    && [Qt.Key_F, Qt.Key_E, Qt.Key_Delete].includes(e.key)))
            return true
        if (e.modifiers & Qt.ControlModifier) {
            switch (e.key) {
            case Qt.Key_F: root.toggleFavorite();                              return true
            case Qt.Key_Delete: if (!root.editing) root.removeCurrent();       return true
            case Qt.Key_E: root.editing ? root.stopEditing() : root.startEditing(); return true
            case Qt.Key_I: root.navigated(); root.panelOpen = !root.panelOpen
                           Qt.callLater(() => root.ensureVisible(root.selected)); return true
            }
            return false
        }
        switch (e.key) {
        case Qt.Key_Left:  root.navigated(); root.select(root.selected - 1); return true
        case Qt.Key_Right: root.navigated(); root.select(root.selected + 1); return true
        case Qt.Key_Down:  root.navigated(); root.moveVertical(1);          return true
        case Qt.Key_Up:    root.navigated(); root.moveVertical(-1);         return true
        }
        if (enter) { root.pick(); return true }
        return false
    }

    Connections {
        target: root.engine
        function onUpdated() {
            root.selected = 0
            root.editing  = false
            gridFlick.contentY = 0
        }
    }

    onVisibleChanged: if (!visible) root.editing = false

    // ── SKELETON SHIMMER ──────────────────────────────────────────────────────
    // A wave across the columns, stepped by the shared 60 fps clock
    property real shimmer: 0
    readonly property bool shimmering: root.visible && root.engine.loading
    onShimmeringChanged: shimmering ? Motion.acquire() : Motion.release()
    Component.onDestruction: if (shimmering) Motion.release()
    Connections {
        target:  Motion
        enabled: root.shimmering
        function onTick(dt) { root.shimmer = (root.shimmer + dt / 1.1) % 1 }
    }

    function ago(iso) {
        const min = Math.round((Date.now() - new Date(iso).getTime()) / 60000)
        if (isNaN(min)) return "unknown"
        if (min < 2)    return "just now"
        if (min < 60)   return min + " min ago"
        if (min < 2880) return Math.round(min / 60) + " h ago"
        return Math.round(min / 1440) + " days ago"
    }

    // ── SMALL PARTS ───────────────────────────────────────────────────────────
    component Kbd: Rectangle {
        property alias text: kbdText.text
        implicitWidth:  kbdText.implicitWidth + 10
        implicitHeight: 18
        radius:       6
        color:        Theme.bgItem
        border.width: 1
        border.color: Theme.outline
        Text {
            id: kbdText
            anchors.centerIn: parent
            font.family:    Theme.textFont
            font.pixelSize: 10
            font.weight:    Font.DemiBold
            color:          Theme.fgMain
        }
    }

    component Hint: Row {
        id: hint
        property string keys
        property string label
        spacing: 4
        Kbd { text: hint.keys; anchors.verticalCenter: parent.verticalCenter }
        Text {
            text:           hint.label
            anchors.verticalCenter: parent.verticalCenter
            font.family:    Theme.textFont
            font.pixelSize: 11
            color:          Theme.fgMuted
        }
    }

    component Chip: Rectangle {
        id: chip
        property alias text: chipText.text
        property bool  ghost: false
        property bool  removable: false
        signal removeClicked()
        implicitWidth:  chipRow.implicitWidth + 20
        implicitHeight: 26
        radius:       13
        color:        ghost ? "transparent" : Theme.bgItem
        border.width: ghost ? 1 : 0
        border.color: Theme.border
        Row {
            id: chipRow
            anchors.centerIn: parent
            spacing: 6
            Text {
                id: chipText
                font.family:    Theme.textFont
                font.pixelSize: 12
                font.weight:    Font.Medium
                color:          chip.ghost ? Theme.fgMuted : Theme.fgMain
            }
            Text {
                visible:        chip.removable
                text:           "×"
                font.family:    Theme.textFont
                font.pixelSize: 13
                color:          Theme.fgMain
                opacity:        0.6
                MouseArea {
                    anchors { fill: parent; margins: -4 }
                    cursorShape: Qt.PointingHandCursor
                    onClicked: chip.removeClicked()
                }
            }
        }
    }

    component SectionHeader: Item {
        id: header
        property string name
        property string count
        width:  parent ? parent.width : 0
        height: root.headerH
        Row {
            anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
            spacing: 8
            Text {
                text:                header.name
                font.family:         Theme.textFont
                font.pixelSize:      11
                font.weight:         Font.DemiBold
                font.capitalization: Font.AllUppercase
                font.letterSpacing:  1
                color:               Theme.fgMuted
            }
            Text {
                text:           header.count
                font.family:    Theme.textFont
                font.pixelSize: 11
                color:          Theme.fgMuted
                opacity:        0.6
            }
        }
    }

    // Chips with × plus an input: Enter adds, Backspace on empty removes the last, Esc done
    component TagEditor: Rectangle {
        id: editor
        implicitHeight: editFlow.implicitHeight + 12
        radius:       12
        color:        Theme.bgItem
        border.width: 1
        border.color: Theme.accent

        Flow {
            id: editFlow
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
            spacing: 6

            Repeater {
                model: root.current ? root.current.tags : []
                delegate: Chip {
                    required property string modelData
                    text:      modelData
                    removable: true
                    color:     Theme.bgItemHover
                    onRemoveClicked: root.removeTag(modelData)
                }
            }

            TextInput {
                id: tagInput
                width:  Math.max(80, editFlow.width - 12)
                height: 26
                verticalAlignment: TextInput.AlignVCenter
                color:          Theme.fgMain
                font.family:    Theme.textFont
                font.pixelSize: 13
                font.weight:    Font.Medium
                clip: true

                Text {
                    anchors.fill:      parent
                    verticalAlignment: Text.AlignVCenter
                    visible:        tagInput.text === ""
                    text:           root.current && root.current.tags.length ? "add tag…" : "type a tag, Enter adds"
                    font:           tagInput.font
                    color:          Theme.fgMuted
                    opacity:        0.55
                }

                Keys.onPressed: (e) => {
                    if (e.modifiers & Qt.ControlModifier) {
                        if (e.key === Qt.Key_E || e.key === Qt.Key_F || e.key === Qt.Key_I) {
                            root.handleKey(e)
                            e.accepted = true
                        }
                        return
                    }
                    switch (e.key) {
                    case Qt.Key_Return:
                    case Qt.Key_Enter:
                        root.addTag(text)
                        text = ""
                        e.accepted = true
                        break
                    case Qt.Key_Backspace:
                        if (text === "" && root.current && root.current.tags.length) {
                            root.removeTag(root.current.tags[root.current.tags.length - 1])
                            e.accepted = true
                        }
                        break
                    case Qt.Key_Escape:
                        root.addTag(text)       // a typed but unconfirmed tag is kept
                        root.stopEditing()
                        e.accepted = true
                        break
                    }
                }

                Component.onCompleted: forceActiveFocus()
            }
        }
    }

    // ── LAYOUT ────────────────────────────────────────────────────────────────
    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top }
        spacing: Theme.gapCard

        // ── SESSION EXPIRED ───────────────────────────────────────────────────
        Rectangle {
            id: banner
            visible: root.engine.sessionExpired && !root.engine.offline
            Layout.fillWidth: true
            implicitHeight: bannerRow.implicitHeight + 20
            radius:       Theme.radiusInner
            color:        Qt.alpha(Theme.accent, 0.12)
            border.width: 1
            border.color: Qt.alpha(Theme.accent, 0.35)

            RowLayout {
                id: bannerRow
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10; leftMargin: 14; rightMargin: 14 }
                spacing: 12

                Text {
                    Layout.alignment: Qt.AlignTop
                    text:           "󰀦"
                    font.family:    Theme.iconFont
                    font.pixelSize: 18
                    color:          Theme.accent
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        Layout.fillWidth: true
                        text:           "TikTok session expired. New stickers won't sync until you log in again."
                        wrapMode:       Text.WordWrap
                        font.family:    Theme.textFont
                        font.pixelSize: 14
                        color:          Theme.fgMain
                    }
                    Text {
                        Layout.fillWidth: true
                        text:           "Last sync " + root.ago(root.engine.lastSync) + " · library still works · re-login steps: reactions README"
                        wrapMode:       Text.WordWrap
                        font.family:    Theme.textFont
                        font.pixelSize: 12
                        color:          Theme.fgMuted
                    }
                }
            }
        }

        // ── OFFLINE ───────────────────────────────────────────────────────────
        ColumnLayout {
            visible: root.engine.offline
            Layout.alignment:    Qt.AlignHCenter   // capped at its content width, so centre it
            Layout.topMargin:    36
            Layout.bottomMargin: 28
            spacing: 10

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 56; Layout.preferredHeight: 56; radius: 28
                color: Qt.alpha(Theme.accentRed, 0.12)
                Text {
                    anchors.centerIn: parent
                    text:           "󰅤"
                    font.family:    Theme.iconFont
                    font.pixelSize: 26
                    color:          Theme.accentRed
                }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 4
                text:           "Can't reach Mercury"
                font.family:    Theme.textFont
                font.pixelSize: 18
                font.weight:    Font.ExtraBold
                color:          Theme.fgMain
            }
            Text {
                Layout.alignment:     Qt.AlignHCenter
                Layout.preferredWidth: 400
                horizontalAlignment: Text.AlignHCenter
                wrapMode:       Text.WordWrap
                lineHeight:     1.2
                text: root.engine.baseUrl === ""
                    ? "No sticker server is set. Add reactionsUrl to private/private.json."
                    : "The sticker server at " + root.engine.baseUrl.replace(/^https?:\/\//, "")
                      + " didn't answer within 3 s. Check that Tailscale is up and the reactions service is running."
                font.family:    Theme.textFont
                font.pixelSize: 14
                color:          Theme.fgMuted
            }
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 6
                implicitWidth:  retryRow.implicitWidth + 36
                implicitHeight: Theme.itemH
                radius: height / 2
                color:  Theme.accent
                Row {
                    id: retryRow
                    anchors.centerIn: parent
                    spacing: 8
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text:           "Retry"
                        font.family:    Theme.textFont
                        font.pixelSize: 14
                        font.weight:    Font.DemiBold
                        color:          Theme.fgOnAccent
                    }
                    Kbd { text: "Enter"; anchors.verticalCenter: parent.verticalCenter }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape:  Qt.PointingHandCursor
                    onClicked:    root.engine.retry()
                }
            }
        }

        // ── GRID + PANEL ──────────────────────────────────────────────────────
        RowLayout {
            visible: !root.engine.offline
            Layout.fillWidth: true
            spacing: Theme.gapCard

            Flickable {
                id: gridFlick
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(root.bodyMax, Math.max(contentHeight,
                                                 root.panelOpen ? panel.implicitHeight : 0))
                contentHeight:  gridCol.implicitHeight + 2 * root.pad
                clip:           true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: gridCol
                    x: root.pad; y: root.pad
                    width:   gridFlick.width - 2 * root.pad
                    spacing: root.sectionGap

                    // Skeleton tiles while a search runs
                    Column {
                        visible: root.engine.loading
                        SectionHeader { name: "Searching…" }
                        Grid {
                            columns: root.cols
                            spacing: root.gap
                            Repeater {
                                model: root.engine.loading ? root.cols * 2 : 0
                                delegate: Rectangle {
                                    required property int index
                                    width: root.tileSize; height: root.tileSize
                                    radius: Theme.radiusInner
                                    color: Qt.alpha(Theme.fgMain, 0.05 + 0.10 * (0.5 - 0.5 * Math.cos(2 * Math.PI * (root.shimmer - (index % root.cols) * 0.08))))
                                }
                            }
                        }
                    }

                    Repeater {
                        model: root.engine.loading ? [] : root.engine.sections
                        delegate: Column {
                            id: section
                            required property var modelData

                            SectionHeader { name: section.modelData.name; count: section.modelData.items.length }

                            Grid {
                                columns: root.cols
                                spacing: root.gap
                                Repeater {
                                    model: section.modelData.items
                                    delegate: GifTile {
                                        required property var modelData
                                        required property int index
                                        readonly property int flatIndex: section.modelData.offset + index
                                        sticker:    root.engine.sticker(modelData)
                                        thumb:      root.engine.thumbUrl(sticker)
                                        size:       root.tileSize
                                        isSelected: flatIndex === root.selected
                                        animate:    isSelected && !root.panelOpen
                                        onHovered:  if (root.hoverSelect && !root.editing) root.selected = flatIndex
                                        onClicked:  { root.selected = flatIndex; root.pick() }
                                        onStarClicked: root.toggleFavorite(sticker)
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        visible: !root.engine.loading && root.engine.flat.length === 0
                        width:   gridCol.width
                        height:  120
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment:   Text.AlignVCenter
                        text:           root.engine.query === "" ? "No stickers yet" : "No stickers match"
                        font.family:    Theme.textFont
                        font.pixelSize: 14
                        color:          Theme.fgMuted
                    }
                }
            }

            // ── DETAIL PANEL ──────────────────────────────────────────────────
            Rectangle {
                id: panel
                visible: root.panelOpen
                Layout.preferredWidth: root.panelW
                Layout.fillHeight:     true
                implicitHeight: panelCol.implicitHeight + 20
                radius:       Theme.radiusInner
                color:        Theme.subtleFill
                border.width: 1
                border.color: Theme.outline
                clip: true

                ColumnLayout {
                    id: panelCol
                    anchors { fill: parent; margins: 10 }
                    spacing: 10

                    Rectangle {
                        Layout.fillWidth:       true
                        Layout.preferredHeight: width
                        radius: 12
                        color:  Theme.bgItem

                        AnimatedImage {
                            anchors.centerIn: parent
                            width:  parent.width * 0.92
                            height: width
                            fillMode: Image.PreserveAspectFit
                            source:   root.panelOpen ? root.engine.thumbUrl(root.current) : ""
                            playing:  true
                            asynchronous: true
                            // A still image stops playback for good, so restart it for each new sticker
                            onStatusChanged: if (status === Image.Ready) playing = true
                        }
                    }

                    Rectangle {
                        id: favButton
                        readonly property bool on: root.current?.favorite ?? false
                        Layout.fillWidth:       true
                        Layout.preferredHeight: 36
                        radius:       18
                        color:        on ? Theme.accent : "transparent"
                        border.width: 1
                        border.color: on ? Theme.accent : Theme.border
                        Row {
                            anchors.centerIn: parent
                            spacing: 8
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text:           favButton.on ? "󰓎" : "󰓒"
                                font.family:    Theme.iconFont
                                font.pixelSize: 15
                                color:          favButton.on ? Theme.fgOnAccent : Theme.fgMain
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text:           favButton.on ? "Favourite" : "Add to favourites"
                                font.family:    Theme.textFont
                                font.pixelSize: 13
                                font.weight:    Font.DemiBold
                                color:          favButton.on ? Theme.fgOnAccent : Theme.fgMain
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape:  Qt.PointingHandCursor
                            onClicked:    root.toggleFavorite()
                        }
                    }

                    Text {
                        text:                "Your tags"
                        font.family:         Theme.textFont
                        font.pixelSize:      11
                        font.weight:         Font.DemiBold
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing:  1
                        color:               Theme.fgMuted
                    }

                    Loader {
                        Layout.fillWidth: true
                        active: root.panelOpen && root.editing
                        visible: active
                        sourceComponent: TagEditor {}
                    }

                    Flow {
                        visible: !root.editing
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: root.current ? root.current.tags : []
                            delegate: Chip { required property string modelData; text: modelData }
                        }
                        Chip {
                            visible: root.current !== null && root.current.tags.length === 0
                            ghost: true
                            text:  "no tags yet"
                        }
                        Chip {
                            ghost: true
                            text:  "+ tag"
                            MouseArea {
                                anchors.fill: parent
                                cursorShape:  Qt.PointingHandCursor
                                onClicked:    root.startEditing()
                            }
                        }
                    }

                    // Guessed by the server from the image; shown for reference, not editable
                    Text {
                        visible:             (root.current?.auto_tags ?? []).length > 0
                        text:                "Auto tags"
                        font.family:         Theme.textFont
                        font.pixelSize:      11
                        font.weight:         Font.DemiBold
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing:  1
                        color:               Theme.fgMuted
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: 6
                        Repeater {
                            model: root.current?.auto_tags ?? []
                            delegate: Chip { required property string modelData; ghost: true; text: modelData }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: root.current !== null
                        text: root.current
                            ? "Used " + root.current.uses + "× · added "
                              + Qt.locale("en_GB").toString(new Date(root.current.added_at), "d MMM")
                              + "\n" + root.current.width + "×" + root.current.height + " · "
                              + (root.current.animated ? "animated" : "static") + " WebP"
                            : ""
                        lineHeight:     1.2
                        font.family:    Theme.textFont
                        font.pixelSize: 12
                        font.features:  { "tnum": 1 }
                        color:          Theme.fgMuted
                    }

                    Item { Layout.fillHeight: true }

                    Column {
                        spacing: 4
                        Hint { keys: "Enter";  label: "copy GIF" }
                        Hint { keys: "Ctrl+F"; label: "favourite" }
                        Hint { keys: "Ctrl+E"; label: root.editing ? "editing · Esc done" : "edit tags" }
                        Hint { keys: "Ctrl+I"; label: "hide details" }
                        Hint { keys: "Ctrl+Del"; label: "remove" }
                    }
                }
            }
        }

        // ── FOOTER ────────────────────────────────────────────────────────────
        Item {
            visible: !root.engine.offline && !root.panelOpen && root.current !== null
            Layout.fillWidth: true
            implicitHeight: Math.max(40, footRow.implicitHeight) + 11

            Rectangle {
                anchors { left: parent.left; right: parent.right; top: parent.top }
                height: 1
                color:  Theme.outline
            }

            RowLayout {
                id: footRow
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 4; rightMargin: 4 }
                height:  Math.max(40, implicitHeight)
                spacing: 10

                Loader {
                    Layout.fillWidth: true
                    active:  root.editing && !root.panelOpen
                    visible: active
                    sourceComponent: TagEditor {}
                }
                Hint { visible: root.editing; keys: "Esc"; label: "done" }

                Text {
                    visible: !root.editing && (root.current?.favorite ?? false)
                    text:           "󰓎"
                    font.family:    Theme.iconFont
                    font.pixelSize: 14
                    color:          Theme.accent
                }
                Text {
                    visible: !root.editing
                    Layout.fillWidth: true
                    elide:          Text.ElideRight
                    textFormat:     Text.StyledText
                    text: {
                        const s = root.current
                        if (!s) return ""
                        const muted = Theme.fgMuted
                        const auto = (s.auto_tags ?? []).filter(t => !s.tags.includes(t))
                        const tags = s.tags.map(t => "#" + root.escapeHtml(t))
                            .concat(auto.map(t => "<font color='" + muted + "'>#" + root.escapeHtml(t) + "</font>"))
                            .join("&nbsp;&nbsp;") || "<font color='" + muted + "'>no tags</font>"
                        return tags + " <font color='" + muted + "'>· used " + s.uses + "×</font>"
                    }
                    font.family:    Theme.textFont
                    font.pixelSize: 13
                    color:          Theme.fgMain
                }
                Row {
                    visible: !root.editing
                    spacing: 12
                    Hint { keys: "↵";  label: "copy" }
                    Hint { keys: "^F"; label: "fav" }
                    Hint { keys: "^E"; label: "tags" }
                    Hint { keys: "^I"; label: "details" }
                }
            }
        }
    }

    function escapeHtml(t) { return t.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;") }
}
