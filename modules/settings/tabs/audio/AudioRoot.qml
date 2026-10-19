import Quickshell
import Quickshell.Io
import QtQuick

// AudioRoot — shared state for the audio tab: Bluetooth profile switching and
// icon lookup. Devices, streams and volumes come from the Audio service (Pipewire).

Item {
    id: ctx

    readonly property var cmds: ({
        btProfile: `
            CARD=$(pactl list cards short | grep bluez_card | awk '{print $2}' | head -1)
            if [ -z "$CARD" ]; then echo "none"; exit 0; fi
            echo "$CARD"
            pactl list cards | grep -A 50 "$CARD" | grep "Active Profile" | head -1 | cut -d: -f2 | xargs
        `,
        btToggle: "bt-toggle"
    })

    readonly property var appIcons: [
        { keys: ["spotify"], icon: "󰓇" },
        { keys: ["discord", "vesktop", "telegram"], icon: "󰙯" },
        { keys: ["firefox", "chrome", "vivaldi"], icon: "󰈹" },
        { keys: ["vlc", "mpv"], icon: "󰕼" },
        { keys: ["game", "steam", "minecraft"], icon: "󰊗" }
    ]
    readonly property string fallbackAppIcon: "󰎆"
    readonly property var sinkIcons: [
        { keys: ["head", "ear", "bud", "bluez"], icon: "󰋋" },
        { keys: ["hdmi", "dp"], icon: "󰍹" }
    ]
    readonly property string fallbackSinkIcon: "󰓃"
    readonly property string fallbackSourceIcon: "󰍬"

    property int currentTab: 0
    property string btProfile: ""
    property string btCard: ""

    Process {
        id: procBtProfile
        command: ["bash", "-c", ctx.cmds.btProfile]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(text || "").trim().split("\n")
                if (lines[0] === "none" || lines.length < 2) {
                    ctx.btCard = ""
                    ctx.btProfile = ""
                } else {
                    ctx.btCard = lines[0].trim()
                    const p = lines[1].trim()
                    ctx.btProfile = p.includes("a2dp") ? "a2dp" : (p === "" ? "" : "hfp")
                }
            }
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: ctx.Window.window ? ctx.Window.window.visible : false
        triggeredOnStart: true
        onTriggered: {
            if (!procBtProfile.running) procBtProfile.running = true
        }
    }

    Process { id: procBtToggle; running: false }

    Timer {
        id: btProfileRefreshDelay
        interval: 600
        repeat: false
        onTriggered: {
            if (!procBtProfile.running) procBtProfile.running = true
        }
    }

    function toggleBtProfile() {
        procBtToggle.command = [ctx.cmds.btToggle]
        procBtToggle.running = true
        Qt.callLater(function() {
            if (!procBtProfile.running) procBtProfile.running = true
            btProfileRefreshDelay.restart()
        })
    }

    function getAppIcon(name) {
        const n = String(name || "").toLowerCase()
        for (let i = 0; i < ctx.appIcons.length; i++) {
            if (ctx.appIcons[i].keys.some(function(k) { return n.includes(k) })) return ctx.appIcons[i].icon
        }
        return ctx.fallbackAppIcon
    }

    function getSinkIcon(name, isOutput) {
        if (!isOutput) return ctx.fallbackSourceIcon
        const n = String(name || "").toLowerCase()
        for (let i = 0; i < ctx.sinkIcons.length; i++) {
            if (ctx.sinkIcons[i].keys.some(function(k) { return n.includes(k) })) return ctx.sinkIcons[i].icon
        }
        return ctx.fallbackSinkIcon
    }
}
