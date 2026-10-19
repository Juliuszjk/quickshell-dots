import QtQuick
import Quickshell.Io
import Quickshell

// CalcEngine — evaluates math expressions via qalc.
// In global mode, plain words are skipped; only strings with math chars are evaluated.
// Emits resultReady(obj) with { name, action, type } or null on failure.

Item {
    id: root

    signal resultReady(var resultObj)


    // Regex to detect math expressions in global mode (no "=" prefix)
    readonly property string mathPattern: "[\\d\\+\\-\\*\\/\\^\\=\\(\\)]"

    // ── STATE ─────────────────────────────────────────────────────────────────
    property string currentQuery: ""

    // ── DEBOUNCE ──────────────────────────────────────────────────────────────
    Timer {
        id: debounce
        interval: 200
        property string pendingQuery: ""
        onTriggered: {
            qalcProcess.command = ["qalc", pendingQuery]
            qalcProcess.running = true
        }
    }

    // ── EVALUATE ──────────────────────────────────────────────────────────────
    function evaluate(query) {
        let q = query.trim()

        // Strip leading "=" (explicit calc mode prefix)
        const isForced = q.startsWith("=")
        if (isForced) q = q.substring(1).trim()

        if (q === "") { resultReady(null); return }

        // In global mode skip plain words — only pass if math chars present
        if (!isForced && !(new RegExp(root.mathPattern).test(q))) { resultReady(null); return }

        currentQuery          = q
        debounce.pendingQuery = q
        debounce.restart()
    }

    // ── PROCESS ───────────────────────────────────────────────────────────────
    Process {
        id: qalcProcess
        stdout: StdioCollector {
            onStreamFinished: {
                const res = text.trim()
                if (res === "" || res.includes("error") || res.includes("warning")) {
                    root.resultReady(null); return
                }

                // e.g. "5 * USD = approx. 19.5 PLN" → cleanAction: "19.5 PLN"
                const parts       = res.split("=")
                const rawAnswer   = parts.length > 1 ? parts[parts.length - 1] : res
                const cleanAction = rawAnswer.replace("approx.", "").trim()

                root.resultReady({ name: res, action: cleanAction, type: "calc" })
            }
        }
    }
}
