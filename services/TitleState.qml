pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// TitleState — remembers whether the bar title uses the accent colour (else the
// plain text colour).

Singleton {
    id: root

    // ── STATE ─────────────────────────────────────────────────────────────────
    // Persisted across restarts in the shell's state dir
    readonly property alias useAccentColor: adapter.useAccentColor

    function toggle() { adapter.useAccentColor = !adapter.useAccentColor }

    FileView {
        path:        Quickshell.statePath("title.json")
        printErrors: false   // the file is missing until the first toggle
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: adapter
            property bool useAccentColor: false
        }
    }
}
