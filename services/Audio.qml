pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

// Audio — single source of truth for volume and mute, backed by native Pipewire.
// Every view (OSD, settings, Dashboard) binds to these nodes, so a change made in one
// place shows up everywhere at once. Volumes are percentages (0–maxVolume).
// The `volume` keybind script writes the cache files below after each change;
// that is reported as stepped() so the OSD can pop up.

Singleton {
    id: root

    readonly property int    maxVolume: 150
    readonly property string cacheDir:  Quickshell.env("HOME") + "/.cache/quickshell"

    signal stepped()
    signal micStepped()   // the mic key (mute / mic volume), shown as a toast

    // ── NODES ─────────────────────────────────────────────────────────────────
    readonly property PwNode sink:   Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    readonly property var audioNodes: Pipewire.nodes.values.filter(n => n.audio !== null)
    readonly property var sinks:   audioNodes.filter(n => n.isSink && !n.isStream)
    readonly property var sources: audioNodes.filter(n => !n.isSink && !n.isStream)
    readonly property var streams: audioNodes.filter(n => n.isSink && n.isStream)

    // Node properties and volumes are only live while the node is tracked
    PwObjectTracker { objects: root.audioNodes }

    // ── DEFAULT SINK / SOURCE ─────────────────────────────────────────────────
    readonly property int  volume:   volumeOf(sink)
    readonly property bool muted:    sink?.audio?.muted ?? false
    readonly property bool micMuted: source?.audio?.muted ?? false

    // Output is headphones: a Bluetooth sink or one Pipewire describes as a headset
    readonly property bool headphones: {
        const s = root.sink
        if (!s) return false
        const p = s.properties ?? {}
        const t = [s.name, s.description, p["device.form-factor"], p["device.icon-name"]].join(" ").toLowerCase()
        return t.includes("bluez") || t.includes("headphone") || t.includes("headset")
    }

    // The connected Bluetooth headset's sink (not always the default one)
    readonly property var headset: sinks.find(n => String(n.name).startsWith("bluez_")) ?? null
    // Its profile, "" without a headset: "a2dp-sink" for music,
    // "headset-head-unit…" for calls with its mic
    readonly property string headsetProfile: headset?.properties["api.bluez5.profile"] ?? ""

    // Switches the headset between music and calls. It can take over 5 s when the
    // headset has to reconnect; views dim their switch while `headsetSwitching`,
    // which lasts until the new profile shows up in Pipewire (a moment after the
    // script ends). setsid lets the script finish if the shell restarts halfway
    // (the headset would stay disconnected), timeout ends one that hangs
    readonly property bool headsetSwitching: btToggle.running || btSettle.running
    property bool _fromMusic: false
    readonly property bool _headsetMusic: headsetProfile.startsWith("a2dp")
    function toggleHeadsetProfile() {
        if (headsetSwitching) return
        _fromMusic = _headsetMusic
        btToggle.running = true
    }
    onHeadsetProfileChanged: if (headsetProfile !== "" && headsetProfile.startsWith("a2dp") !== _fromMusic) btSettle.stop()
    Process {
        id: btToggle
        command: ["setsid", "--fork", "--wait", "timeout", "30", Quickshell.shellDir + "/scripts/bt-toggle"]
        onExited: code => {
            if (code === 0 && (root.headsetProfile === "" || root._headsetMusic === root._fromMusic)) btSettle.restart()
        }
    }
    Timer { id: btSettle; interval: 3000 }

    // ── ACTIONS ───────────────────────────────────────────────────────────────
    function volumeOf(node) {
        return node?.audio ? Math.round(node.audio.volume * 100) : 0
    }

    function setVolume(node, percent) {
        if (!node?.audio) return
        node.audio.volume = Math.max(0, Math.min(root.maxVolume, percent)) / 100
    }

    function toggleMute(node) {
        if (node?.audio) node.audio.muted = !node.audio.muted
    }

    function setDefault(node) {
        if (node.isSink) Pipewire.preferredDefaultAudioSink = node
        else             Pipewire.preferredDefaultAudioSource = node
    }

    // Display name: streams carry it in properties, devices in description
    function labelOf(node) {
        if (!node) return ""
        if (node.isStream) {
            const p = node.properties
            return p["application.name"] || p["media.name"] || node.name || "Unknown App"
        }
        return node.description || node.nickname || node.name
    }

    // ── KEYBIND TRIGGER ───────────────────────────────────────────────────────
    // Only the fact that a file was rewritten matters, the values come from Pipewire
    component StepWatcher: FileView {
        property bool ready: false
        watchChanges: true
        preload:      true
        printErrors:  false
        onFileChanged: reload()
        signal stepped()
        onLoaded: {
            if (ready) stepped()
            ready = true
        }
    }

    StepWatcher { path: root.cacheDir + "/volume"; onStepped: root.stepped() }
    // The mic key shows a toast (Toasts), not the OSD
    StepWatcher { path: root.cacheDir + "/mic"; onStepped: root.micStepped() }
}
