import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../theme.js" as Theme
import "./services"
import "./utils"
import "./components"

// Picker — full-screen wallpaper picker. The selected wallpaper fills the screen
// (blurred, dimmed) behind a carousel; search and colour filters sit above it,
// the file details and matugen colour schemes below. The picker recolours
// itself with the previewed scheme; the desktop changes only on Enter: the
// picker fades away and, on a layer under the windows, the card lifts and the
// blurred wallpaper comes into focus from it (ApplyFx) before awww sets it.
//
// Keys:   ← →  wallpaper · ↑ ↓  colour scheme · Enter  apply (awww + matugen)
//         Esc  close without changes · typing  search
// Mouse:  click a card to select it and the selected one to apply · wheel
//         scrolls · click a scheme or a colour filter · click outside to close
//
// Thumbnails and schemes come from scripts/wp-index, run in the background while
// the picker is open; it only redoes new or changed wallpapers.

PanelWindow {
    id: root
    anchors { top: true; bottom: true; left: true; right: true }
    color: Qt.rgba(0, 0, 0, 0.65 * backdrop.opacity)    // until the backdrop's picture has loaded

    WlrLayershell.layer:         WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.namespace:     Config.wpNamespace

    // Not `closed`: that name is taken by the window's own signal
    signal dismissed()

    // ── STATE ─────────────────────────────────────────────────────────────────
    property var    wallpapers: []
    property string current:    ""      // path of the wallpaper on the desktop
    property bool   indexed:    false   // the index has been read at least once
    property string hue:        ""      // colour filter, "" = all
    property int    vi:         0       // selected virtual index (see Carousel)
    property int    scheme:     0
    property var    applied:    null    // { path, scheme } taken on Enter

    readonly property bool applying: applied !== null

    readonly property string query: search.text.trim().toLowerCase()
    readonly property var results: {
        const terms = query.split(/\s+/).filter(t => t.length > 0)
        return wallpapers.filter(w => (hue === "" || w.bucket === hue)
                                   && terms.every(t => w.name.toLowerCase().includes(t)))
    }
    readonly property int  count:    results.length
    // Wrapping needs more wallpapers than slots, or the same one shows twice
    readonly property bool looping:  query === "" && hue === "" && count > carousel.slots
    readonly property var  entry:    count > 0 ? results[(vi % count + count) % count] : null
    readonly property var  palettes: entry ? entry.palettes : []
    readonly property int  schemeIndex: Math.max(0, Math.min(scheme, palettes.length - 1))
    readonly property var  palette:  palettes.length ? palettes[schemeIndex] : null

    readonly property var hueNames: [["rose", "Rose"], ["amber", "Amber"], ["green", "Green"],
                                     ["blue", "Blue"], ["violet", "Violet"], ["neutral", "Neutral"]]
    readonly property var hues: hueNames
        .map(([key, label]) => {
            const w = wallpapers.find(w => w.bucket === key && w.palettes.length)
            return w ? { key: key, label: label, dot: w.palettes[0].accent } : null
        })
        .filter(h => h !== null)

    // Card sizes follow the screen width; 16:9 like most wallpapers
    readonly property int cardW:  Math.round(width * 0.3)
    readonly property int cardH:  Math.round(cardW * 9 / 16)
    readonly property int sideW:  Math.round(cardW * 0.18)
    readonly property int panelW: Math.round(cardW * 1.4)

    // ── ACTIONS ───────────────────────────────────────────────────────────────
    function dismiss() { dismissed() }

    function move(step) {
        if (count === 0 || applying) return
        vi = looping ? vi + step : ((vi + step) % count + count) % count
        scheme = 0
    }

    function pick(v) {
        vi = v
        scheme = 0
    }

    function moveScheme(step) {
        if (palettes.length === 0 || applying) return
        scheme = ((schemeIndex + step) % palettes.length + palettes.length) % palettes.length
    }

    // Puts the selection on `path` (or the first result) without the slide
    function selectPath(path) {
        const i = results.findIndex(w => w.path === path)
        carousel.instant = true
        vi = Math.max(0, i)
        carousel.instant = false
        scheme = 0
    }

    function apply() {
        if (!entry || applying) return
        applied = { path: entry.path, scheme: schemeIndex }
        // Also without schemes: Settings must not keep the last wallpaper's
        colorsCache.setText(JSON.stringify({ sources: palettes.map(p => p.source), palettes: palettes }))
        leave.start()
        fx.start(Qt.rect(carousel.x + (carousel.width - cardW) / 2, carousel.y + (carousel.height - cardH) / 2,
                         cardW, cardH),
                 entry.thumb, entry.path)
    }

    // Once the animation covers the screen: the same picture goes on the desktop
    // without a transition, and the picker closes when awww has it. A daemon started
    // here is detached (setsid), so it outlives the picker and qs.
    function setWallpaper() {
        setter.command = ["bash", "-c", `
            if ! pgrep -x "awww-daemon" > /dev/null; then setsid -f awww-daemon > /dev/null 2>&1; sleep 0.5; fi
            ln -sf '${quoted(applied.path)}' '${Config.symlinkPath}' && \
            awww img '${Config.symlinkPath}' ${Config.swwwTransition}
        `]
        setter.running = true
    }

    function quoted(path) { return path.replace(/'/g, "'\\''") }

    Process {
        id: setter
        // Only now: matugen's hook restarts qs, which would cut a running awww short
        onExited: {
            Quickshell.execDetached(["bash", "-c", `
                matugen image '${root.quoted(root.applied.path)}' --mode dark --source-color-index ${root.applied.scheme}
                '${Config.indexScript}' > /dev/null 2>&1    # next open starts on this one
            `])
            hold.start()
        }
    }
    // awww returns before its first frame is up
    Timer { id: hold; interval: 150; onTriggered: root.dismiss() }

    // A new search or filter starts at the desktop's wallpaper, or the first match.
    // Later in the event loop: `results` and `looping` must have caught up first.
    function restart() { selectPath(looping ? current : "") }
    onQueryChanged: Qt.callLater(restart)
    onHueChanged:   Qt.callLater(restart)

    WpIndex {
        id: wpIndex
        onParsed: data => {
            if (root.applying) return    // the applied entry must stay put
            // Keep the selection when the indexer brings a changed list, unless it
            // still sits on the old desktop wallpaper: then follow the new one
            const keep = root.entry && root.entry.path !== root.current ? root.entry.path
                                                                         : data.current
            root.current    = data.current
            root.wallpapers = data.wallpapers
            root.indexed    = true
            Qt.callLater(root.selectPath, keep)
        }
    }

    FileView {
        id:          colorsCache
        path:        Config.cacheColorsFile
        preload:     false
        blockWrites: true    // the window goes away right after the write
    }

    PickerPalette { id: pc; palette: root.palette }

    // ── VIEW ──────────────────────────────────────────────────────────────────
    Backdrop {
        id: backdrop
        anchors.fill: parent
        source:       root.entry ? root.entry.thumb : ""
    }

    // Closes on a background click and scrolls the carousel. The wheel is taken
    // here: a WheelHandler on the window never got it past this MouseArea
    MouseArea {
        property real acc: 0
        anchors.fill: parent
        enabled:      !root.applying    // Enter is final: no closing or browsing under the fade
        onClicked:    root.dismiss()
        onWheel: e => {
            // Touchpads send small steps: one card per notch's worth
            acc += Math.abs(e.angleDelta.x) > Math.abs(e.angleDelta.y) ? e.angleDelta.x : -e.angleDelta.y
            while (Math.abs(acc) >= 120) {
                const step = Math.sign(acc)
                root.move(step)
                acc -= step * 120
            }
        }
    }

    Item {
        id: content
        anchors.fill: parent
        enabled:      !root.applying
        NumberAnimation on opacity { from: 0; to: 1; duration: 180; easing.type: Easing.OutQuad }

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom:           carousel.top
            anchors.bottomMargin:     Theme.radiusOuter    // plus the carousel's own margin
            width:   root.panelW
            spacing: Theme.padCard

            SearchBar {
                id: search
                width:   parent.width
                pc:      pc
                counter: `${root.count} / ${root.wallpapers.length}`
                onMoved:       d => root.move(d)
                onSchemeMoved: d => root.moveScheme(d)
                onConfirmed:   root.apply()
                onCancelled:   root.dismiss()
            }

            HueChips {
                anchors.horizontalCenter: parent.horizontalCenter
                pc:      pc
                hues:    root.hues
                current: root.hue
                onChosen: key => root.hue = key
            }
        }

        Carousel {
            id: carousel
            anchors.verticalCenter:   parent.verticalCenter
            anchors.verticalCenterOffset: -Theme.radiusOuter
            width:     parent.width
            height:    root.cardH + 2 * Theme.radiusOuter    // room for the outline
            pc:        pc
            results:   root.results
            looping:   root.looping
            vi:        root.vi
            cardW:     root.cardW
            cardH:     root.cardH
            sideW:     root.sideW
            emptyText: !root.indexed ? (wpIndex.indexing ? "Indexing wallpapers…" : "No wallpapers found")
                                     : root.wallpapers.length === 0 ? "No wallpapers found"
                                     : `No wallpapers match “${search.text.trim()}”`
            onPicked:    v => root.pick(v)
            onActivated: root.apply()
        }

        InfoPanel {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top:              carousel.bottom
            anchors.topMargin:        Theme.radiusOuter
            width:  root.panelW
            pc:     pc
            entry:  root.entry
            scheme: root.schemeIndex
            onSchemeChosen: i => root.scheme = i
            onConfirmed:    root.apply()
        }
    }

    // The apply animation plays on the wallpaper only: this surface sits under the
    // windows and over awww's. It shows the same backdrop as the picker, so the
    // picker can fade off it without a seam.
    PanelWindow {
        id: fxWindow
        visible: root.applying
        anchors { top: true; bottom: true; left: true; right: true }
        color:   "black"

        WlrLayershell.layer:         WlrLayer.Bottom
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.namespace:     Config.wpNamespace + "-fx"

        Backdrop {
            id: fxBackdrop
            anchors.fill: parent
            source:       root.entry ? root.entry.thumb : ""    // loaded ahead, while browsing
        }

        ApplyFx {
            id: fx
            anchors.fill: parent
            pc:           pc
            backdrop:     fxBackdrop
            onCovered:    root.setWallpaper()
        }
    }

    // Enter: the whole picker fades off the animation's surface, then lets go of
    // the keyboard
    SequentialAnimation {
        id: leave
        ParallelAnimation {
            NumberAnimation { target: content;  property: "opacity"; to: 0; duration: 300; easing.type: Easing.OutQuad }
            NumberAnimation { target: backdrop; property: "opacity"; to: 0; duration: 300; easing.type: Easing.OutQuad }
        }
        ScriptAction { script: root.visible = false }
    }

    Component.onCompleted: {
        wpIndex.load()
        search.focusInput()
    }
}
