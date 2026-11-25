pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../utils"

// BarStyle — the bar's look: separate pills, or blocks merged into the top edge
// ("docked" and "liquid" differ in how the blocks' outer ends meet the screen
// sides; "frame" adds a thin frame around the whole screen). Picked from the
// clock's dropdown; persisted in the shell's state dir.

Singleton {
    id: root

    readonly property var styles: [
        { id: "pills",  name: "Pills",  hint: "Separate pills" },
        { id: "docked", name: "Docked", hint: "Blocks flush with the top edge" },
        { id: "liquid", name: "Liquid", hint: "Blocks run down the screen sides" },
        { id: "frame",  name: "Frame",  hint: "Thin frame around the screen" }
    ]

    // ── SIZES ─────────────────────────────────────────────────────────────────
    // Shared by the bar, its merged background and the frame's exclusive zones
    readonly property int barH:   40   // bar strip height, also its exclusive zone
    readonly property int frameW: 6    // the "frame" style's border width

    // ── STATE ─────────────────────────────────────────────────────────────────
    readonly property string style:  styles.some(s => s.id === adapter.style) ? adapter.style : "pills"
    readonly property bool   merged: style !== "pills"
    // Focus mode hides the bar, frame included: its revealed parts look docked
    readonly property bool   frame:  style === "frame" && !FocusMode.active
    // Merged, the blocks are drawn by BarBackground and the pills stay clear
    readonly property color  pillBg: merged ? "transparent" : Colors.bg

    function set(id) { adapter.style = id }

    FileView {
        path:        Quickshell.statePath("bar.json")
        printErrors:  false   // the file is missing until the first change
        watchChanges: true
        onFileChanged:    reload()
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: adapter
            property string style: "pills"
        }
    }
}
