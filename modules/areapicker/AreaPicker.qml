import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "."

// AreaPicker — screenshot / OCR region picker. open(action) freezes the focused
// monitor (grim writes an uncompressed frame to the runtime dir: ~35 ms against
// ~115 ms for PNG), then shows PickerWindow, kept loaded between shots, on top
// of that frame; the window cuts the selection out of it through
// scripts/area-shot, so the result is exactly what was on screen. `action`
// ("copy", "save", "edit", "text") runs right after the selection; empty leaves
// the choice to the toolbar. IPC: `qs ipc call picker open [action]` / `close`.

Scope {
    id: root

    readonly property string framePath: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/qs-area-frame.ppm"

    property string preset: ""
    property var    screen: null

    function open(action) {
        if (!loader.item || loader.item.visible || grab.running) return
        const mon = Hyprland.focusedMonitor
        root.screen = Quickshell.screens.find(s => s.name === mon?.name) ?? Quickshell.screens[0]
        root.preset = action || ""
        grab.command = ["grim", "-t", "ppm", "-o", root.screen.name, root.framePath]
        grab.running = true
    }

    function close() {
        if (loader.item) loader.item.stop()
        Quickshell.execDetached(["rm", "-f", root.framePath])
    }

    Process {
        id: grab
        onExited: code => { if (code === 0) loader.item.start(root.preset) }
    }

    Loader {
        id: loader
        sourceComponent: PickerWindow {
            screen:    root.screen ?? Quickshell.screens[0]
            framePath: root.framePath
            onFinished: root.close()
        }
    }

    IpcHandler {
        target: "picker"
        function open(action: string): void { root.open(action) }
        function close(): void              { root.close() }
    }
}
