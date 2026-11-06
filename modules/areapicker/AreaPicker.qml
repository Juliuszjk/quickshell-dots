import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "."
import "../../services" as Svc

// AreaPicker — screenshot / OCR region picker. open(action) freezes the focused
// monitor (scripts/screen-grab: grim writes an uncompressed frame to the runtime
// dir, ~35 ms against ~115 ms for PNG, with inactive windows briefly at full
// opacity), then shows PickerWindow, kept loaded between shots, on top
// of that frame; the window cuts the selection out of it through
// scripts/area-shot, so the result is exactly what was on screen. `action`
// ("copy", "save", "edit", "text", "record") runs right after the selection;
// empty leaves the choice to the toolbar, which also switches between a
// screenshot and a recording (it opens on the screenshot side unless the
// action is "record"). "record" hands the region to
// Svc.ScreenRecorder once the picker is gone, so it isn't in the recording.
// Mode "screen" without an action copies the whole monitor right away, still
// through the window for its flash and thumbnail (Dashboard → Tools → Screen).
// IPC: `qs ipc call picker open [action]`, `openMode <action> <area|window|screen>`, `close`.

Scope {
    id: root

    readonly property string framePath: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/qs-area-frame.ppm"

    property string preset: ""
    property string mode:   "area"
    property var    screen: null

    function open(action, mode) {
        if (!loader.item || loader.item.visible || grab.running) return
        const mon = Hyprland.focusedMonitor
        root.screen = Quickshell.screens.find(s => s.name === mon?.name) ?? Quickshell.screens[0]
        root.preset = action || ""
        root.mode   = mode || "area"
        grab.command = [Quickshell.shellDir + "/scripts/screen-grab", root.screen.name, root.framePath]
        grab.running = true
    }

    function close() {
        if (loader.item) loader.item.stop()
        Quickshell.execDetached(["rm", "-f", root.framePath])
    }

    Process {
        id: grab
        onExited: code => {
            if (code !== 0) return
            const action = root.mode === "screen" && root.preset === "" ? "copy" : root.preset
            loader.item.start(action, root.mode)
        }
    }

    Loader {
        id: loader
        sourceComponent: PickerWindow {
            screen:    root.screen ?? Quickshell.screens[0]
            framePath: root.framePath
            onFinished: root.close()
            onRecordRequested: region => { recordDelay.region = region; recordDelay.restart() }
        }
    }

    Timer {
        id: recordDelay
        property string region: ""
        interval: 250
        onTriggered: Svc.ScreenRecorder.start("region:" + region)
    }

    IpcHandler {
        target: "picker"
        function open(action: string): void { root.open(action, "area") }
        function openMode(action: string, mode: string): void { root.open(action, mode) }
        function close(): void              { root.close() }
    }
}
