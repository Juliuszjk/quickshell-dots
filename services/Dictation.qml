pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Dictation — state of the speech-to-text daemon (Daily/dictation, PROTOCOL.md):
// one persistent connection to its socket, newline-delimited JSON both ways. The
// daemon broadcasts every event to every client and sends a full `state` on
// connect, so the bar, the drag overlay and the caption window all read this.
// While the daemon is down `available` is false and the connection is retried
// every 2 s, quietly (see CONNECTION). `elapsed` ticks only while listening.

Singleton {
    id: root

    readonly property string socketPath: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/dictation/sock"

    readonly property bool available: sock.connected

    // ── STATE (from `state` / `text` / `level`) ───────────────────────────────
    property string state:       "idle"   // idle loading listening transcribing paused error
    property string mode:        ""       // type drag window test
    property string confirmed:   ""       // stable words
    property string partial:     ""       // words still changing
    property real   level:       0        // 0..1, ~30 Hz while listening (views ease it)
    property bool   modelLoaded: false
    property string error:       ""

    // listening counts the model load too: the daemon records while it loads
    readonly property bool listening: state === "listening" || state === "loading"
    readonly property bool busy:      state !== "idle" && state !== "error"
    readonly property string text:    (confirmed + (confirmed && partial ? " " : "") + partial).trim()

    property real _elapsedBase: 0   // seconds, from the last `state`
    property real _elapsedAt:   0   // when it came (ms)
    property int  elapsed:      0   // whole seconds of recording
    readonly property string elapsedText: Math.floor(elapsed / 60) + ":" + String(elapsed % 60).padStart(2, "0")

    // ── RESULTS ───────────────────────────────────────────────────────────────
    property var    lastFinal:    null   // { text, pasted, openedWindow, app }
    property var    probeResult:  null   // { x, y, editable, app, rect: [x, y, w, h] | null }
    property string testSentence: ""
    property var    testResult:   null   // { sentence, text, wer, diff: [[op, word]], saved }

    signal finalReceived(var final)
    signal copied()
    signal probed(var result)
    signal testStarted(string sentence)
    signal testFinished(var result)
    signal failed(string message)

    // ── COMMANDS ──────────────────────────────────────────────────────────────
    function send(obj) {
        if (!sock.connected) return false
        sock.write(JSON.stringify(obj) + "\n")
        sock.flush()
        return true
    }
    function start(mode)  { return send({ cmd: "start", mode: mode || "type" }) }
    function toggle()     { return send({ cmd: "toggle" }) }
    // x, y: global logical px of the drop point (drag mode), optional
    function stop(x, y) {
        return x === undefined ? send({ cmd: "stop" })
                               : send({ cmd: "stop", x: Math.round(x), y: Math.round(y) })
    }
    function cancel()     { return send({ cmd: "cancel" }) }
    function pause()      { return send({ cmd: "pause" }) }
    function resume()     { return send({ cmd: "resume" }) }
    function clear()      { return send({ cmd: "clear" }) }
    function copy()       { return send({ cmd: "copy" }) }
    function probe(x, y)  { return send({ cmd: "probe", x: Math.round(x), y: Math.round(y) }) }
    function status()     { return send({ cmd: "status" }) }

    // ── CONNECTION ────────────────────────────────────────────────────────────
    // Down is a normal state (not installed, unloaded, restarting), and a
    // refused connect is logged by Quickshell, so it only connects once the
    // socket file is there: a stat every 2 s (a read of a socket fails with
    // NotAFile, a missing one with FileNotFound). A stale socket left by a
    // crash is retried every 10 s instead.
    Socket {
        id: sock
        path: root.socketPath
        connected: false
        onConnectedChanged: {
            if (connected) { root._failures = 0; root._connecting = false; return }
            // The daemon went away mid-session: nothing it promised will come
            root.state = "idle"; root.mode = ""; root.level = 0
            root.confirmed = ""; root.partial = ""
            root._elapsedBase = 0
            root._tick()
        }
        // Only a refused connect counts (not the daemon closing a live one)
        onError: if (root._connecting) { root._connecting = false; root._failures++ }
        parser: SplitParser {
            splitMarker: "\n"
            onRead: line => root._handle(line)
        }
    }

    property int  _failures:   0
    property bool _connecting: false
    property int  _waited:     0   // 2 s steps since the last try with a stale socket

    FileView {
        id: sockProbe
        printErrors: false
        onLoadFailed: err => {
            if (err !== FileViewError.NotAFile || sock.connected) return
            if (root._failures > 0 && ++root._waited < 5) return
            root._waited = 0
            root._connecting = true
            sock.connected = true
        }
    }

    Timer {
        interval: 2000
        repeat:   true
        running:  !sock.connected
        triggeredOnStart: true
        // Setting the path again is what makes it stat the file again
        onTriggered: { sockProbe.path = ""; sockProbe.path = root.socketPath }
    }

    function _handle(line) {
        let e
        try { e = JSON.parse(line) } catch (err) { return }
        switch (e.ev) {
        case "state":
            root.mode        = String(e.mode ?? "")
            root.confirmed   = String(e.confirmed ?? "")
            root.partial     = String(e.partial ?? "")
            root.modelLoaded = !!e.model_loaded
            root.error       = String(e.error ?? "")
            root._elapsedBase = Number(e.elapsed) || 0
            root._elapsedAt   = Date.now()
            root.state       = String(e.state ?? "idle")
            if (!root.listening) root.level = 0
            root._tick()
            break
        case "level":
            root.level = Math.max(0, Math.min(1, Number(e.v) || 0))
            break
        case "text":
            root.confirmed = String(e.confirmed ?? "")
            root.partial   = String(e.partial ?? "")
            break
        case "final":
            root.lastFinal = { text: String(e.text ?? ""), pasted: !!e.pasted,
                               openedWindow: !!e.opened_window, app: String(e.app ?? "") }
            root.finalReceived(root.lastFinal)
            break
        case "copied":
            root.copied()
            break
        case "probe":
            root.probeResult = { x: Number(e.x) || 0, y: Number(e.y) || 0, editable: !!e.editable,
                                 app: String(e.app ?? ""),
                                 rect: Array.isArray(e.rect) && e.rect.length === 4 ? e.rect.map(Number) : null }
            root.probed(root.probeResult)
            break
        case "test":
            root.testResult   = null
            root.testSentence = String(e.sentence ?? "")
            root.testStarted(root.testSentence)
            break
        case "test_result":
            root.testResult = { sentence: String(e.sentence ?? ""), text: String(e.text ?? ""),
                                wer: Number(e.wer) || 0, saved: String(e.saved ?? ""),
                                diff: Array.isArray(e.diff) ? e.diff : [] }
            root.testFinished(root.testResult)
            break
        case "error":
            root.error = String(e.message ?? "")
            root.failed(root.error)
            break
        }
    }

    function _tick() {
        root.elapsed = Math.floor(root._elapsedBase
                       + (root.state === "listening" ? (Date.now() - root._elapsedAt) / 1000 : 0))
    }
    Timer {
        interval: 250   // whole seconds, but without lagging up to one behind
        repeat:   true
        running:  root.state === "listening"
        onTriggered: root._tick()
    }
}
