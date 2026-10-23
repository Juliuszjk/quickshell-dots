pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Cava — audio spectrum from `cava` (raw ASCII output) for the Media tab's
// visualiser, standing in for Caelestia's C++ cava provider. Runs only while
// `running` is true (the tab binds it to "shown and playing"); `values` holds
// `bars` numbers in 0..1.

Singleton {
    id: root

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property int bars:      60
    readonly property int framerate: 60
    readonly property int maxRange:  1000

    // ── STATE ─────────────────────────────────────────────────────────────────
    property bool running: false
    property var  values:  []

    onRunningChanged: if (!running) root.values = []

    // The config goes to a runtime file, since cava only reads one from a path
    readonly property string config: [
        "[general]",
        "bars = " + root.bars,
        "framerate = " + root.framerate,
        "autosens = 1",
        "[input]",
        "method = pipewire",
        "source = auto",
        "[output]",
        "method = raw",
        "raw_target = /dev/stdout",
        "data_format = ascii",
        "ascii_max_range = " + root.maxRange,
        "bar_delimiter = 59",
        "frame_delimiter = 10",
        "[smoothing]",
        "noise_reduction = 60"
    ].join("\n")

    Process {
        running: root.running
        command: ["sh", "-c",
                  "conf=\"${XDG_RUNTIME_DIR:-/tmp}/quickshell-cava.conf\"; printf '%s\\n' \"$1\" > \"$conf\"; exec cava -p \"$conf\"",
                  "sh", root.config]
        stdout: SplitParser {
            onRead: line => {
                const parts = line.split(";")
                const out   = new Array(root.bars)
                for (let i = 0; i < root.bars; i++)
                    out[i] = (Number(parts[i]) || 0) / root.maxRange
                root.values = out
            }
        }
    }
}
