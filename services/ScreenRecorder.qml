pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// ScreenRecorder — screen recording through scripts/screen-record
// (gpu-screen-recorder). The script keeps "<start epoch>\t<file>" in the
// runtime dir while it records; watching that file is the whole state, so a
// recording started or stopped elsewhere shows up too. `elapsed` ticks only
// while recording. Area and window recordings pick their region in the area
// picker (action "record"), which calls start() with it.

Singleton {
    id: root

    readonly property string stateFile: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/qs-recording"
    readonly property string script:    Quickshell.shellDir + "/scripts/screen-record"
    readonly property string folder:    Quickshell.env("HOME") + "/Videos/Screen Recordings"

    // Options for the next recording (Dashboard → Tools)
    property bool desktopAudio: true
    property bool mic:          false

    property bool   recording: false
    property real   startedAt: 0      // epoch seconds
    property string file:      ""
    property int    elapsed:   0      // seconds

    readonly property string elapsedText: Math.floor(elapsed / 60) + ":" + String(elapsed % 60).padStart(2, "0")

    // target: "screen:<output>" or "region:WxH+X+Y"
    function start(target) {
        if (root.recording) return
        Quickshell.execDetached([root.script, "start", target, root.desktopAudio ? "1" : "0", root.mic ? "1" : "0"])
    }
    function stop() { Quickshell.execDetached([root.script, "stop"]) }

    FileView {
        path:         root.stateFile
        watchChanges: true
        printErrors:  false
        onFileChanged: reload()
        onLoaded: {
            const parts = text().trim().split("\t")
            root.startedAt = parseInt(parts[0], 10) || 0
            root.file      = parts[1] || ""
            root.recording = root.startedAt > 0
            root.tick()
        }
        onLoadFailed: { root.recording = false; root.file = ""; root.elapsed = 0 }
    }

    function tick() { root.elapsed = root.recording ? Math.max(0, Math.round(Date.now() / 1000 - root.startedAt)) : 0 }
    Timer {
        interval: 1000
        repeat:   true
        running:  root.recording
        onTriggered: root.tick()
    }
}
