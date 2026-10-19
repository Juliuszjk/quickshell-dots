import QtQuick
import Quickshell.Io
import Quickshell

// TranslateEngine — translates text via the `trans` CLI tool (translate-shell).
// Brief mode (/t): short translation.  Dictionary mode (/def): full definition.
// Emits resultReady(obj) with { name, action, type } or null on failure.

Item {
    id: root

    signal resultReady(var resultObj)


    // ── STATE ─────────────────────────────────────────────────────────────────
    property string currentQuery: ""

    // ── DEBOUNCE ──────────────────────────────────────────────────────────────
    Timer {
        id: debounce
        interval: 400
        property string pendingQuery: ""
        property string src:    "auto"
        property string tgt:    "en"
        property bool   isDict: false

        onTriggered: {
            const safeQuery = pendingQuery.replace(/'/g, "'\\''")
            const modeFlag  = isDict ? "-d" : "-b"
            const langFlag  = src === "auto" ? ("-t " + tgt) : ("-s " + src + " -t " + tgt)
            // Strip leading blank lines that trans sometimes emits
            const cmd = `trans ${modeFlag} ${langFlag} -no-ansi '${safeQuery}' | sed '/^[[:space:]]*$/d'`
            transProcess.command = ["bash", "-c", cmd]
            transProcess.running = true
        }
    }

    // ── TRANSLATE ─────────────────────────────────────────────────────────────
    function translate(query, sourceLang, targetLang, dictionaryMode) {
        const q = query.trim()
        if (q === "") { resultReady(null); return }

        currentQuery          = q
        debounce.pendingQuery = q
        debounce.src          = sourceLang
        debounce.tgt          = targetLang
        debounce.isDict       = dictionaryMode
        debounce.restart()
    }

    // ── PROCESS ───────────────────────────────────────────────────────────────
    Process {
        id: transProcess
        stdout: StdioCollector {
            onStreamFinished: {
                const res = text.trim()
                if (res === "" || res.includes("Did you mean") || res.includes("Connection timed out")) {
                    root.resultReady(null); return
                }
                root.resultReady({ name: res, action: res, type: debounce.isDict ? "translate_dict" : "translate" })
            }
        }
    }
}
