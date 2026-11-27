pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// VoiceCommands — state of the voice-commands daemon (always-on Vosk commands).
// The daemon keeps {"state", "last", "at"} in the runtime dir, rewritten (by
// rename) on start and after every executed command; the file is gone while it
// isn't running. `recognised` fires once per new command, never for the state
// found at startup.

Singleton {
    id: root

    readonly property string stateDir:  (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/voice-commands"
    readonly property string stateFile: stateDir + "/state.json"

    property bool   running: false
    property bool   paused:  false
    property string last:    ""
    property real   at:      0

    signal recognised(string phrase)

    property bool _seen: false   // a state was read before: later changes are news

    // The watch can't see a file appear in a missing directory (the shell may
    // start before the daemon first ran), so make the directory before watching
    Process {
        running: true
        command: ["mkdir", "-p", root.stateDir]
        onExited: stateView.path = root.stateFile
    }

    FileView {
        id: stateView
        watchChanges: true
        printErrors:  false
        onFileChanged: reload()
        onLoaded: {
            let s
            try { s = JSON.parse(text()) } catch (e) { return }   // a half-read file; the next change fixes it
            const at = Number(s.at) || 0
            const fresh = root._seen && at !== root.at
            root.running = true
            root.paused  = s.state === "paused"
            root.last    = String(s.last ?? "")
            root.at      = at
            root._seen   = true
            if (fresh && root.last !== "") root.recognised(root.last)
        }
        onLoadFailed: { root.running = false; root.paused = false; root._seen = true }
    }
}
