pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// TrayPins — tray icons pinned to the bar; the others wait behind the tray's
// "⋯" button. Keyed by the tray item's id, persisted in the shell's state dir.
// Toggled from the item's dropdown or with a middle click.

Singleton {
    id: root

    readonly property var pinned: adapter.pinned

    function isPinned(id) { return root.pinned.includes(id) }
    function toggle(id) {
        if (!id) return
        adapter.pinned = isPinned(id) ? root.pinned.filter(p => p !== id) : root.pinned.concat([id])
    }

    FileView {
        path:        Quickshell.statePath("tray.json")
        printErrors: false   // the file is missing until the first pin
        watchChanges: true
        onFileChanged:    reload()
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: adapter
            property var pinned: []
        }
    }
}
