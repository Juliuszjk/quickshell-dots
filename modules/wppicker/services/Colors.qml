import QtQuick
import Quickshell.Io
import "../utils"

// Fetches matugen source-color candidates via wp-source-colors.sh.
// Writes JSON to a tmp file; FileView reads it (avoids stdout.onReadyRead).

Item {
    id: root

    // sources: ["#hex", ...] — 4 source colors for swatch display
    // palettes: [{bg, accent, accentBlue, accentRed, fgMain, fgOnAccent}, ...]
    property var  sources:      []
    property var  palettes:     []
    property bool loadingColors: false

    // Legacy alias so existing code using previewColors still works
    property var previewColors: sources

    Process {
        id:      colorProc
        running: false
        onExited: colorsFile.reload()
    }

    Process { id: cacheProc; running: false }

    FileView {
        id:           colorsFile
        path:         Config.colorsTmpFile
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
                    root.sources  = ["#555555", "#666666", "#777777", "#888888"]
                    root.palettes = []
                }
            } catch (_) {
                root.sources  = ["#555555", "#666666", "#777777", "#888888"]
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
