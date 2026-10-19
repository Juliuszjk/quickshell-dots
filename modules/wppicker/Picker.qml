import QtQuick
import Quickshell
import Quickshell.Wayland
import "./services"
import "./utils"
import "./components/search"
import "./components/carousel"
import "./components/overlay"

// Full-screen wallpaper picker with an accordion carousel.
//
// Navigation:  ← / → arrow keys or hover to select, Enter or click to apply.
// Search:      type in the search bar to filter by filename.
// Dismiss:     Escape or click the background.
//
// On Enter: opens a colour-preview overlay showing matugen source-color
//           candidates 0–3 (extracted via --dry-run, no side effects).
//           Enter again = apply wallpaper + regenerate theme, Escape = back.

PanelWindow {
    id: root
    anchors { top: true; bottom: true; left: true; right: true }
    color: Qt.rgba(0, 0, 0, 0.65)

    WlrLayershell.layer:         WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.namespace:     Config.wpNamespace

    property bool blockMouse:          false
    property bool overlayVisible:      false
    property bool isMouseActive:       false
    property real sleepX:              -1
    property real sleepY:              -1
    property string pendingPath:       ""
    property int    selectedColorIndex: 0
    property bool   embedded:          false

    signal closed()

    function dismiss() {
        if (embedded)
            closed()
        else
            Qt.quit()
    }

    function resetMouseTracking() {
        isMouseActive = false
        sleepX        = -1
        sleepY        = -1
    }

    WpEngine {
        id: engine
        onReady: root.filterAll("")
    }

    Timer {
        id:          mouseBlockTimer
        interval:    400
        onTriggered: root.blockMouse = false
    }

    Colors {
        id: colors
    }

    HoverHandler {
        id: mouseTracker

        onPointChanged: {
            const px = point.position.x
            const py = point.position.y

            if (root.sleepX === -1) {
                root.sleepX = px
                root.sleepY = py
                return
            }

            if (!root.isMouseActive) {
                if (Math.abs(px - root.sleepX) > 2 || Math.abs(py - root.sleepY) > 2)
                    root.isMouseActive = true
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: { if (!root.overlayVisible) root.dismiss() }
    }

    SearchBar {
        id: searchBar
        anchors.top:              parent.top
        anchors.topMargin:        80
        anchors.horizontalCenter: parent.horizontalCenter
        overlayMode: root.overlayVisible
        dimmed:      root.overlayVisible

        onFilterChanged: query => root.filterAll(query)
        onNavigateHorizontal: delta => {
            if (root.overlayVisible)
                root.selectedColorIndex = Math.max(0, Math.min(3, root.selectedColorIndex + delta))
            else
                root.moveSelection(delta)
        }
        onConfirm: {
            if (root.overlayVisible) root.applyConfirmed()
            else                     root.openColorOverlay()
        }
        onDismiss: {
            if (root.overlayVisible) root.closeOverlay()
            else                     root.dismiss()
        }
    }

    Carousel {
        id: carousel
        anchors.centerIn: parent
        overlayVisible: root.overlayVisible
        blockMouse:     root.blockMouse || !root.isMouseActive
        onSelectionChanged: idx => {
            carousel.highlightMoveDuration = 380
            carousel.selectedIndex = idx
        }
        onItemActivated:    root.openColorOverlay()
    }

    ColorOverlay {
        id: colorOverlay
        anchors.centerIn: parent
        visible_:           root.overlayVisible
        wallpaperName:      carousel.selectedName()
        previewColors:      colors.previewColors
        loadingColors:      colors.loadingColors
        selectedColorIndex: root.selectedColorIndex
    }

    function filterAll(query) {
        root.resetMouseTracking()
        const terms = query.trim().toLowerCase().split(/\s+/).filter(t => t.length > 0)
        const matched = engine.wallpapers.filter(wp =>
            terms.length === 0 || terms.every(t => wp.name.toLowerCase().includes(t))
        )
        carousel.filterAll(matched, query)
    }

    function moveSelection(step) {
        if (!carousel.hasResults()) return
        root.resetMouseTracking()
        root.blockMouse = true
        mouseBlockTimer.restart()
        carousel.moveSelection(step, searchBar.text.trim() !== "")
    }

    function openColorOverlay() {
        if (!carousel.hasResults()) return
        root.pendingPath        = carousel.selectedPath()
        root.selectedColorIndex = 0
        root.overlayVisible     = true
        colors.fetch(root.pendingPath)
    }

    function closeOverlay() {
        root.overlayVisible = false
        colors.clear()
        root.pendingPath    = ""
        searchBar.focusInput()
    }

    function applyConfirmed() {
        if (root.pendingPath === "") return

        const safePath   = root.pendingPath.replace(/'/g, "'\\''")
        const symlinkDst = Config.symlinkPath
        const transition = Config.swwwTransition
        const cmd = `
            if ! pgrep -x "awww-daemon" > /dev/null; then awww-daemon & sleep 0.5; fi && \
            ln -sf '${safePath}' '${symlinkDst}' && \
            awww img '${symlinkDst}' ${transition} & \
            matugen image '${safePath}' --mode dark --source-color-index ${root.selectedColorIndex}
        `
        Quickshell.execDetached(["bash", "-c", cmd])
        root.dismiss()
    }

    Component.onCompleted: {
        root.resetMouseTracking()
        searchBar.focusInput()
    }
}
