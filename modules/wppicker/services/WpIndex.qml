import QtQuick
import Quickshell
import Quickshell.Io
import "../utils"

// WpIndex — the wallpaper list with thumbnails and matugen schemes, read from the
// cache scripts/wp-index writes. load() reads the cached index at once and starts
// the indexer, which only redoes new or changed wallpapers and prints the fresh
// index; a changed one is announced again. A run cut short by closing the picker
// is finished detached, so a long first indexing is not lost.

Item {
    id: root

    readonly property bool indexing: indexer.running

    // { current: path, wallpapers: [{ name, path, ext, w, h, size, thumb, bucket,
    //   palettes: [{ source, accent, bgCard, … }] }] }, newest first
    signal parsed(var data)

    property string _last: ""

    function load() {
        root._parse(file.text())
        indexer.running = true
    }

    function _parse(text) {
        text = text.trim()
        if (text === "" || text === root._last) return
        root._last = text
        try {
            root.parsed(JSON.parse(text))
        } catch (e) {
            console.warn("WpIndex: bad index:", e)
        }
    }

    FileView {
        id:           file
        path:         Config.indexFile
        blockLoading: true     // the cached list is there on the first frame
        printErrors:  false    // missing until the indexer's first run
        watchChanges: false
    }

    // The fresh index comes from stdout: file.reload() still returned the old
    // text right after the indexer had rewritten the file
    Process {
        id:      indexer
        command: [Config.indexScript, "--print"]
        stdout:  StdioCollector { onStreamFinished: root._parse(text) }
    }

    Component.onDestruction: if (indexer.running) Quickshell.execDetached([Config.indexScript])
}
