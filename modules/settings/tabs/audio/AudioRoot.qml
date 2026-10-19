import Quickshell
import Quickshell.Io
import QtQuick

Item {
    id: ctx

    required property var shell

    readonly property var cfg: ({
        refreshRate: 1500,
        settingsCmd: "pavucontrol"
    })

    readonly property var cmds: ({
        btProfile: `
            CARD=$(pactl list cards short | grep bluez_card | awk '{print $2}' | head -1)
            if [ -z "$CARD" ]; then echo "none"; exit 0; fi
            echo "$CARD"
            pactl list cards | grep -A 50 "$CARD" | grep "Active Profile" | head -1 | cut -d: -f2 | xargs
        `,
        status: `
            echo "DEF_SINK:$(pactl get-default-sink 2>/dev/null)"
            echo "DEF_SOURCE:$(pactl get-default-source 2>/dev/null)"
            echo "SINKS:$(pactl -f json list sinks 2>/dev/null | jq -c . || echo '[]')"
            echo "SOURCES:$(pactl -f json list sources 2>/dev/null | jq -c . || echo '[]')"
            echo "APPS:$(pactl -f json list sink-inputs 2>/dev/null | jq -c . || echo '[]')"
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
    property bool isDraggingAny: false
    property string btProfile: ""
    property string btCard: ""
    property string defSourceName: ""

    ListModel { id: appsModelData }
    ListModel { id: outputModelData }
    ListModel { id: inputModelData }

    readonly property alias appsModel: appsModelData
    readonly property alias outputModel: outputModelData
    readonly property alias inputModel: inputModelData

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
        running: ctx.shell.visible
        triggeredOnStart: true
        onTriggered: {
            if (!procBtProfile.running) procBtProfile.running = true
        }
    }

    Process {
        id: procStatus
        command: ["bash", "-c", ctx.cmds.status]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(text || "").trim().split("\n")
                let defSink = "", defSource = ""

                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim()

                    if (line.startsWith("DEF_SINK:")) {
                        defSink = line.substring(9)
                    } else if (line.startsWith("DEF_SOURCE:")) {
                        defSource = line.substring(11)
                        ctx.defSourceName = defSource
                    } else if (line.startsWith("SINKS:")) {
                        try {
                            const sinks = JSON.parse(line.substring(6))
                            const outData = sinks.map(function(s) {
                                return {
                                    id: s.index,
                                    name: s.name,
                                    desc: s.description || s.name,
                                    isDefault: (s.name === defSink),
                                    muted: s.mute,
                                    vol: getVol(s)
                                }
                            })
                            syncModel(outputModel, outData)
                        } catch (e) { console.log("Parse error Sinks:", e) }
                    } else if (line.startsWith("SOURCES:")) {
                        try {
                            const sources = JSON.parse(line.substring(8)).filter(function(s) {
                                return !s.name.endsWith(".monitor")
                            })
                            const inData = sources.map(function(s) {
                                return {
                                    id: s.index,
                                    name: s.name,
                                    desc: s.description || s.name,
                                    isDefault: (s.name === defSource),
                                    muted: s.mute,
                                    vol: getVol(s)
                                }
                            })
                            syncModel(inputModel, inData)
                        } catch (e) { console.log("Parse error Sources:", e) }
                    } else if (line.startsWith("APPS:")) {
                        try {
                            const apps = JSON.parse(line.substring(5))
                            const appData = apps.map(function(a) {
                                return {
                                    id: a.index,
                                    name: "",
                                    desc: (a.properties && (a.properties["application.name"] || a.properties["media.name"])) || "Unknown App",
                                    isDefault: false,
                                    muted: a.mute,
                                    vol: getVol(a)
                                }
                            })
                            syncModel(appsModel, appData)
                        } catch (e) { console.log("Parse error Apps:", e) }
                    }
                }
            }
        }
    }

    Timer {
        interval: ctx.cfg.refreshRate
        repeat: true
        running: ctx.shell.visible
        onTriggered: refreshStatus()
    }

    Process { id: procBtToggle; running: false }

    Timer {
        id: refreshTimer
        interval: 400
        repeat: false
        onTriggered: refreshStatus()
    }

    Timer {
        id: btProfileRefreshDelay
        interval: 600
        repeat: false
        onTriggered: {
            if (!procBtProfile.running) procBtProfile.running = true
        }
    }

    function cmdSetDefault(type, id) {
        return "pactl set-default-" + (type === "sink" ? "sink" : "source") + " " + id
    }

    function cmdToggleMute(type, id) {
        return "pactl set-" + (type === "app" ? "sink-input" : type) + "-mute " + id + " toggle"
    }

    function cmdSetVol(type, id, vol) {
        return "pactl set-" + (type === "app" ? "sink-input" : type) + "-volume " + id + " " + vol + "%"
    }

    function refreshStatus() {
        if (procStatus.running) return
        procStatus.running = true
    }

    function runCmd(cmd) {
        Quickshell.execDetached(["bash", "-c", cmd])
    }

    function runCmdRefresh(cmd) {
        Quickshell.execDetached(["bash", "-c", cmd])
        refreshTimer.restart()
    }

    function openPavucontrol() {
        Quickshell.execDetached([ctx.cfg.settingsCmd])
        Qt.quit()
    }

    function toggleBtProfile() {
        procBtToggle.command = [ctx.cmds.btToggle]
        procBtToggle.running = true
        Qt.callLater(function() {
            if (!procBtProfile.running) procBtProfile.running = true
            btProfileRefreshDelay.restart()
        })
    }

    function getVol(item) {
        try {
            return parseInt(Object.values(item.volume)[0].value_percent)
        } catch (e) {
            return 0
        }
    }

    function syncModel(model, dataArray) {
        const currentIds = dataArray.map(function(d) { return d.id })

        for (const d of dataArray) {
            let found = -1
            for (let j = 0; j < model.count; j++) {
                if (model.get(j).id === d.id) {
                    found = j
                    break
                }
            }
            if (found >= 0) {
                model.setProperty(found, "name", d.name)
                model.setProperty(found, "desc", d.desc)
                model.setProperty(found, "isDefault", d.isDefault)
                model.setProperty(found, "muted", d.muted)
                if (!model.get(found).isDragging) model.setProperty(found, "vol", d.vol)
            } else {
                d.isDragging = false
                model.append(d)
            }
        }

        for (let j = model.count - 1; j >= 0; j--) {
            if (!currentIds.includes(model.get(j).id)) model.remove(j)
        }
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
