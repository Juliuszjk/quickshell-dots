import QtQuick
import Quickshell.Io
import "../utils"

// Colors — matugen source-colour candidates for the picked wallpaper, from
// wp-source-colors.sh. It writes JSON to a tmp file that a FileView reads (avoids
// stdout.onReadyRead); the FileView gets its path only after a successful run, so
// it never tries to read a file that isn't there yet.

Item {
    id: root

    // sources: ["#hex", ...] — 4 source colors for swatch display
    // palettes: [{bg, accent, accentBlue, accentRed, fgMain, fgOnAccent}, ...]
    property var  sources:      []
    property var  palettes:     []

    // Neutral swatches while the wallpaper's own colours are unknown (data, not theme)
    readonly property var placeholderSources: ["#555555", "#666666", "#777777", "#888888"]
    property bool loadingColors: false

    Process {
        id:      colorProc
        running: false
        onExited: function(code) {
            if (code !== 0) {
                root.loadingColors = false
                root.sources  = root.placeholderSources
                root.palettes = []
                return
            }
            colorsFile.path = Config.colorsTmpFile
            colorsFile.reload()
        }
    }

    Process { id: cacheProc; running: false }

    FileView {
        id:           colorsFile
        path:         ""
        preload:      false
        watchChanges: false
        onTextChanged: {
            root.loadingColors = false
            try {
                const raw = JSON.parse(text().trim())
                // New format: {sources: [...], palettes: [...]}
                if (raw && Array.isArray(raw.sources) && raw.sources.length === 4) {
                    root.sources  = raw.sources
                    root.palettes = raw.palettes
                    cacheProc.command = ["bash", "-c",
                        `mkdir -p "$(dirname '${Config.cacheColorsFile}')" && cp '${Config.colorsTmpFile}' '${Config.cacheColorsFile}'`]
                    cacheProc.running = true
                // Legacy format: plain array of 4 hex strings
                } else if (Array.isArray(raw) && raw.length === 4) {
                    root.sources  = raw
                    root.palettes = []
                } else {
                    root.sources  = root.placeholderSources
                    root.palettes = []
                }
            } catch (_) {
                root.sources  = root.placeholderSources
                root.palettes = []
            }
        }
    }

    function fetch(imagePath) {
        root.sources  = []
        root.palettes = []
        root.loadingColors = true
        colorProc.command  = ["bash", Config.colorsScript, imagePath, Config.colorsTmpFile]
        colorProc.running  = true
    }

    function clear() {
        root.sources  = []
        root.palettes = []
    }
}
