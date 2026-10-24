pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Tailscale — whether the tailnet is up, followed live through `tailscale debug
// watch-ipn` (jq keeps only the state number; 6 = Running), and how many of the
// user's own devices are online (nodes shared in from other accounts don't
// count), read once when a view asks: refreshPeers(). Read-only: switching it
// needs sudo, so it's left to the terminal.

Singleton {
    id: root

    readonly property string icon: "󰕥"

    property bool available: false   // the daemon answered at least once
    property int  state:     0
    readonly property bool running: state === 6
    property int  online:    0       // own devices online, this one excluded
    property int  total:     0       // own devices, this one excluded

    // ── STATE (event stream) ──────────────────────────────────────────────────
    // pdeathsig on every stage: the pipeline ends with the shell
    Process {
        id: watch
        command: ["setpriv", "--pdeathsig", "TERM", "--", "sh", "-c",
                  "setpriv --pdeathsig TERM -- tailscale debug watch-ipn --initial"
                  + " | setpriv --pdeathsig TERM -- jq --unbuffered -c 'select(.State != null) | .State'"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const n = parseInt(line, 10)
                if (isNaN(n)) return
                root.available = true
                root.state = n
            }
        }
        onExited: retry.start()
    }
    Timer {
        id: retry
        interval: 10000
        onTriggered: watch.running = true
    }

    // ── OWN DEVICES (on demand) ───────────────────────────────────────────────
    function refreshPeers() { if (root.running && !peers.running) peers.running = true }

    Process {
        id: peers
        command: ["sh", "-c", "tailscale status --json | jq -r '.Self.UserID as $me"
                  + " | [.Peer[]? | select(.UserID == $me)] | \"\\([.[] | select(.Online)] | length) \\(length)\"'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const n = text.trim().split(" ").map(x => parseInt(x, 10))
                if (n.length !== 2 || n.some(isNaN)) return
                root.online = n[0]
                root.total  = n[1]
            }
        }
    }
}
