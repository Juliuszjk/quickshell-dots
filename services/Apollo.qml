pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Apollo — live status of the Apollo voice assistant (~/Documents/Projects/apollo).
// `apollo monitor` prints one JSON line with the whole status on every change:
// mode (idle, listening, thinking, speaking), the words heard so far, Whisper's
// transcript, the reply and the current voice level. When the daemon is not
// running the command exits and is retried every few seconds; when Apollo isn't
// installed it isn't retried at all.

Singleton {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property string command: Quickshell.env("HOME") + "/Documents/Projects/apollo/bin/apollo"
    readonly property int    retryMs: 3000

    // ── STATE ─────────────────────────────────────────────────────────────────
    property string mode:    "idle"
    property string partial: ""     // rough live words while listening (Vosk)
    property string heard:   ""     // what Whisper understood
    property string reply:   ""     // what Apollo says
    property real   level:   0      // 0..1, the mic while listening, the voice while speaking
    readonly property bool active:    mode !== "idle"
    readonly property bool connected: monitor.running
    // Active, or idle for a moment after a reply so it can still be read
    readonly property bool shown:     active || linger.running
    readonly property int  lingerMs:  2500

    onModeChanged: if (mode === "idle" && reply !== "") linger.restart()

    Timer { id: linger; interval: root.lingerMs }

    Process {
        id: monitor
        // pdeathsig: the monitor only writes on a change, so it would never notice
        // the shell is gone and would outlive every restart
        command: ["sh", "-c", "[ -x \"$1\" ] || exit 127; exec setpriv --pdeathsig TERM \"$1\" monitor",
                  "apollo", root.command]
        running: true
        stdout: SplitParser {
            onRead: (line) => {
                try {
                    const s = JSON.parse(line)
                    root.mode    = s.state
                    root.partial = s.partial
                    root.heard   = s.heard
                    root.reply   = s.reply
                    root.level   = s.level
                } catch (e) {}
            }
        }
        onExited: code => {
            root.mode = "idle"
            root.level = 0
            if (code !== 127) retry.restart()
        }
    }

    Timer {
        id: retry
        interval: root.retryMs
        onTriggered: monitor.running = true
    }
}
