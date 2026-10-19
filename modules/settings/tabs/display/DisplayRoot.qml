import Quickshell
import Quickshell.Io
import QtQuick

Item {
    id: ctx

    readonly property var cfg: ({
        refreshRate: 8000
    })

      readonly property string pathBase: Quickshell.env("HOME") + "/.config/hypr"
      readonly property string hyprLua:  pathBase + "/hyprland.lua"
      readonly property string themeLua: pathBase + "/theme.lua"
      readonly property string idleConf: pathBase + "/hypridle.conf"

    readonly property var cmds: ({
        monInfo: "hyprctl -j monitors 2>/dev/null | jq -r '.[] | \"\\(.name)|\\(.width)x\\(.height)|\\(.refreshRate|floor)\"'",
        briGet: "brightnessctl -m -d intel_backlight 2>/dev/null | cut -d, -f4 | tr -d '% ' || echo 50",
        get readAll() {
            const L = ctx.themeLua, I = ctx.hyprLua, D = ctx.idleConf
            const getn =
              "getn() {\n"
              + "  awk -v s=\"$1\" -v k=\"$2\" \x27"
              + "/^[[:space:]]*#/{next}"
              + " $0~s\"[[:space:]]*=?[[:space:]]*\\\\{\" {b=1;next}"
              + " b&&/^[[:space:]]*\\\\}/{b=0}"
              + " b&&/^[[:space:]]*#/{next}"
              + " b&&$0~\"^[[:space:]]*\"k\"[[:space:]]*=\""
              + " {sub(/^[^=]+=[[:space:]]*/,\"\");gsub(/[[:space:],#].*/,\"\");print;exit}"
              + "\x27 \"$3\" 2>/dev/null; }\n"
            const geti =
                "geti() { grep -A3 \"$1\" '" + D + "' | grep -oP '(?<=timeout = )\\d+' | head -1; }\n"
            return getn + geti
                + "echo \"gin:$(getn general     gaps_in              '" + L + "')\"\n"
                + "echo \"gout:$(getn general     gaps_out             '" + L + "')\"\n"
                + "echo \"bsz:$(getn general     border_size          '" + L + "')\"\n"
                + "echo \"rob:$(getn general     resize_on_border     '" + L + "')\"\n"
                + "echo \"tear:$(getn general     allow_tearing        '" + L + "')\"\n"
                + "echo \"round:$(getn decoration  rounding             '" + L + "')\"\n"
                + "echo \"aop:$(getn decoration  active_opacity       '" + L + "')\"\n"
                + "echo \"iop:$(getn decoration  inactive_opacity     '" + L + "')\"\n"
                + "echo \"shad:$(getn shadow      enabled              '" + L + "')\"\n"
                + "echo \"blur:$(getn blur        enabled              '" + L + "')\"\n"
                + "echo \"sens:$(getn input       sensitivity          '" + I + "')\"\n"
                + "echo \"rrate:$(getn input       repeat_rate          '" + I + "')\"\n"
                + "echo \"rdel:$(getn input       repeat_delay         '" + I + "')\"\n"
                + "echo \"nlock:$(getn input       numlock_by_default   '" + I + "')\"\n"
                + "echo \"nscr:$(getn touchpad    natural_scroll       '" + I + "')\"\n"
                + "echo \"sfac:$(getn touchpad    scroll_factor        '" + I + "')\"\n"
                + "echo \"vrr:$(hyprctl getoption misc:vrr 2>/dev/null | grep -oP '(?<=int: )\\d')\"\n"
                + "echo \"vfr:$(hyprctl getoption debug:vfr 2>/dev/null | grep -oP '(?<=bool: )\\w+')\"\n"
                + "echo \"anim:$(hyprctl getoption animations:enabled 2>/dev/null | grep -oP '(?<=bool: )\\w+')\"\n"
                + "echo \"nrs:$(hyprctl getoption render:new_render_scheduling 2>/dev/null | grep -oP '(?<=bool: )\\w+')\"\n"
                + "echo \"ds:$(hyprctl getoption render:direct_scanout 2>/dev/null | grep -oP '(?<=bool: )\\w+')\"\n"
                + "echo \"fzs:$(hyprctl getoption xwayland:force_zero_scaling 2>/dev/null | grep -oP '(?<=bool: )\\w+')\"\n"
                + "echo \"foa:$(hyprctl getoption misc:focus_on_activate 2>/dev/null | grep -oP '(?<=bool: )\\w+')\"\n"
                + "echo \"mmd:$(hyprctl getoption misc:mouse_move_enables_dpms 2>/dev/null | grep -oP '(?<=bool: )\\w+')\"\n"
                + "echo \"kmd:$(hyprctl getoption misc:key_press_enables_dpms 2>/dev/null | grep -oP '(?<=bool: )\\w+')\"\n"
                + "echo \"sw:$(hyprctl getoption misc:enable_swallow 2>/dev/null | grep -oP '(?<=bool: )\\w+')\"\n"
                + "echo \"idim:$(geti  '=== MONITOR DIM ===')\"\n"
                + "echo \"ilock:$(geti '=== LOCKSCREEN ===')\"\n"
                + "echo \"ioff:$(geti  '=== TURN OFF SCREEN ===')\"\n"
                + "[ -f /tmp/night_mode_state ] && echo \"night:$(cat /tmp/night_mode_state)\" || echo \"night:0\"\n"
        },
        nightDay: "killall -q hyprsunset 2>/dev/null; echo 0 > /tmp/night_mode_state; notify-send -h string:x-canonical-private-synchronous:night-notify -i \"$HOME/.config/quickshell/assets/icons/notifications/clear-sky.png\" \"Night Light\" \"Day Mode (Disabled)\"",
        nightEvening: "killall -q hyprsunset 2>/dev/null; sleep 0.1; hyprsunset -t 4000 & disown; echo 1 > /tmp/night_mode_state; notify-send -h string:x-canonical-private-synchronous:night-notify -i \"$HOME/.config/quickshell/assets/icons/notifications/half-moon.png\" \"Night Light\" \"Evening Mode (4000K)\"",
        nightNight: "killall -q hyprsunset 2>/dev/null; sleep 0.1; hyprsunset -t 2500 & disown; echo 2 > /tmp/night_mode_state; notify-send -h string:x-canonical-private-synchronous:night-notify -i \"$HOME/.config/quickshell/assets/icons/notifications/full-moon.png\" \"Night Light\" \"Night Mode (2500K)\"",
        get openConf() {
            return ["kitty", "-e", "yazi", ctx.pathBase]
        }
    })

    readonly property var nightModesMap: [
        { l: "Day", i: "󰖨", v: 0 },
        { l: "Evening", i: "󰆉", v: 1 },
        { l: "Night", i: "󰖔", v: 2 }
    ]
    readonly property var vrrModesMap: [
        { l: "Off", i: "󰒿", v: 0 },
        { l: "Always", i: "󰑖", v: 1 },
        { l: "Fullscreen", i: "󰍹", v: 2 }
    ]
    readonly property var perfFlagsMap: [
        { p: "debug:vfr", live: true, f: "h", icon: "󱐋", label: "Variable Frame Rate", desc: "Lowers GPU usage when idle", prop: "vfr" },
        { p: "animations:enabled", live: true, f: "h", icon: "󰏘", label: "Animations", desc: "Window & workspace animations", prop: "animationsOn" },
        { p: "decoration:blur:enabled", live: true, f: "l", icon: "󰊠", label: "Blur", desc: "Frosted glass effect behind windows", prop: "blurOn" },
        { p: "decoration:shadow:enabled", live: true, f: "l", icon: "󰔎", label: "Shadows", desc: "Drop shadow underneath windows", prop: "shadowOn" },
        { p: "render:new_render_scheduling", live: false, f: "h", icon: "󰓧", label: "New Render Scheduling", desc: "Better frame pacing — needs restart", prop: "newRenderSched" },
        { p: "render:direct_scanout", live: false, f: "h", icon: "󰍹", label: "Direct Scanout", desc: "Bypass compositor fullscreen — needs restart", prop: "directScanout" }
    ]
    readonly property var lookFlagsMap: [
        { p: "general:resize_on_border", f: "l", live: true, icon: "󰁌", label: "Resize on Border", desc: "Drag borders/gaps to resize windows", prop: "resizeOnBorder" },
        { p: "general:allow_tearing", f: "l", live: true, icon: "󰎁", label: "Allow Tearing", desc: "Screen tearing for lower latency", prop: "allowTearing" }
    ]
    readonly property var inputFlagsMap: [
        { p: "input:touchpad:natural_scroll", f: "i", live: true, icon: "󱕱", label: "Natural Scroll", desc: "Reverse touchpad scroll direction", prop: "naturalScroll" },
        { p: "input:numlock_by_default", f: "i", live: true, icon: "󰎠", label: "Numlock on Start", desc: "Numlock enabled at login", prop: "numlockDefault" }
    ]
    readonly property var tweakFlagsMap: [
        { p: "xwayland:force_zero_scaling", live: true, icon: "󰊿", label: "Force Zero Scaling", desc: "Fix XWayland HiDPI scaling", prop: "forceZeroScaling" },
        { p: "misc:focus_on_activate", live: true, icon: "󰖯", label: "Focus on Activate", desc: "Auto-focus apps when opened", prop: "focusOnActivate" },
        { p: "misc:mouse_move_enables_dpms", live: true, icon: "󰍽", label: "Mouse Wakes Display", desc: "Move mouse to wake from sleep", prop: "mouseDpms" },
        { p: "misc:key_press_enables_dpms", live: true, icon: "󰌌", label: "Key Wakes Display", desc: "Key press wakes the screen", prop: "keyDpms" },
        { p: "misc:enable_swallow", live: true, icon: "󰆣", label: "Window Swallowing", desc: "Terminal hides when spawning app", prop: "swallowing" }
    ]

    property int currentTab: 0
    property int brightness: 50
    property bool briDragging: false
    property int nightMode: 0

    property var monitors: []
    property string monitorName: ""
    property string monitorRes: ""
    property int monitorHz: 0
    property bool showModes: false

    // Two-step logic state
    property var allModes: []
    property var visibleResolutions: []
    property var visibleRefreshRates: []
    property string stagedRes: ""
    property int stagedHz: 0

    property int vrrMode: 0
    property bool vfr: true
    property bool animationsOn: true
    property bool blurOn: true
    property bool shadowOn: false
    property bool newRenderSched: true
    property bool directScanout: true

    property int rounding: 10
    property real activeOpacity: 1.0
    property real inactiveOpacity: 0.8
    property int gapsIn: 5
    property int gapsOut: 10
    property int borderSize: 2
    property bool resizeOnBorder: false
    property bool allowTearing: false

    property real sensitivity: 0.5
    property bool naturalScroll: false
    property real scrollFactor: 0.4
    property int repeatRate: 40
    property int repeatDelay: 600
    property bool numlockDefault: true
    property bool forceZeroScaling: true
    property bool focusOnActivate: true
    property bool mouseDpms: true
    property bool keyDpms: true
    property bool swallowing: false
    property int idleDim: 600
    property int idleLock: 900
    property int idleOff: 1200

    property bool _nightBusy: false

    // Buduje zagnieżdżoną tabelę Lua z dwukropkowej ścieżki, np. "decoration:blur:enabled"
    // -> "decoration = { blur = { enabled = true } }"
    function luaNestedExpr(parts, value) {
        if (parts.length === 1) return parts[0] + " = " + value
       return parts[0] + " = { " + luaNestedExpr(parts.slice(1), value) + " }"
    }
    
    function cmdHyprEval(path, value) {
       const parts = path.split(":").map(p => p.trim())
       const luaVal = (typeof value === "boolean") ? (value ? "true" : "false") : value
       return "hyprctl eval \"hl.config({ " + luaNestedExpr(parts, luaVal) + " })\""
    }

    FileView {
        id: briStateWatcher
        path: Quickshell.env("HOME") + "/.cache/quickshell/brightness"
        watchChanges: true
        preload: true
        onFileChanged: reload()
        onTextChanged: {
            const raw = text().trim()
            if (ctx.briDragging || raw.indexOf("silent") !== -1) return
            const v = parseInt(raw, 10)
            if (!isNaN(v)) {
                ctx.brightness = Math.max(1, Math.min(100, v))
            }
        }
    }

    FileView {
        id: nightStateWatcher
        path: "/tmp/night_mode_state"
        watchChanges: true
        preload: true
        onFileChanged: reload()
        onTextChanged: {
            if (ctx._nightBusy) return
            const v = parseInt(text().trim(), 10)
            if (!isNaN(v)) {
                ctx.nightMode = Math.max(0, Math.min(2, v))
            }
        }
    }

    Process {
        id: procMonInfo
        command: ["bash", "-c", ctx.cmds.monInfo]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(text).trim().split("\n").filter(function(l) { return l.length > 0 })
                let mons = []
                let foundCurrent = false
                lines.forEach(function(l) {
                    const p = l.split("|")
                    if (p.length >= 3) {
                        mons.push({ name: p[0], res: p[1], hz: parseInt(p[2], 10) })
                        if (p[0] === ctx.monitorName) foundCurrent = true
                    }
                })
                ctx.monitors = mons
                if (mons.length > 0 && (!ctx.monitorName || !foundCurrent)) {
                    ctx.monitorName = mons[0].name
                    ctx.monitorRes = mons[0].res
                    ctx.monitorHz = mons[0].hz
                }
                Qt.callLater(ctx.loadModes)
            }
        }
    }

    Process {
        id: procModes
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = String(text).trim().split("\n").filter(function(l) { return l.length > 0 })
                let parsedModes = []
                
                lines.forEach(function(l) {
                    const m = l.match(/^(\d+x\d+)@([\d.]+)/)
                    if (!m) return
                    const res = m[1]
                    const hz = Math.floor(parseFloat(m[2]))
                    
                    let exists = false
                    for (let i = 0; i < parsedModes.length; i++) {
                        if (parsedModes[i].res === res && parsedModes[i].hz === hz) {
                            exists = true
                            break
                        }
                    }
                    if (!exists) {
                        parsedModes.push({ res: res, hz: hz })
                    }
                })
                
                ctx.allModes = parsedModes
                ctx.updateVisibleModes()
            }
        }
    }

    Process {
        id: procBriGet
        command: ["bash", "-c", ctx.cmds.briGet]
        running: false
        stdout: StdioCollector {
            onStreamFinished: {
                const n = parseInt(String(text).trim(), 10)
                if (!isNaN(n)) ctx.brightness = n
            }
        }
    }

    Process {
        id: procReadAll
        running: false
        command: ["bash", "-c", ctx.cmds.readAll]
        stdout: StdioCollector {
            onStreamFinished: {
                String(text).trim().split("\n").forEach(function(l) {
                    const p = l.split(":")
                    if (p.length < 2) return
                    const k = p[0]
                    const sv = p.slice(1).join(":")
                    const iv = parseInt(sv, 10)
                    const fv = parseFloat(sv)
                    const bv = (sv.trim() === "1" || sv.trim() === "true")

                    if (k === "vrr") ctx.vrrMode = isNaN(iv) ? 0 : iv
                    else if (k === "vfr") ctx.vfr = bv
                    else if (k === "anim") ctx.animationsOn = bv
                    else if (k === "blur") ctx.blurOn = bv
                    else if (k === "shad") ctx.shadowOn = bv
                    else if (k === "nrs") ctx.newRenderSched = bv
                    else if (k === "ds") ctx.directScanout = bv
                    else if (k === "fzs") ctx.forceZeroScaling = bv
                    else if (k === "foa") ctx.focusOnActivate = bv
                    else if (k === "mmd") ctx.mouseDpms = bv
                    else if (k === "kmd") ctx.keyDpms = bv
                    else if (k === "sw") ctx.swallowing = bv
                    else if (k === "round") ctx.rounding = isNaN(iv) ? 10 : iv
                    else if (k === "aop") ctx.activeOpacity = isNaN(fv) ? 1.0 : fv
                    else if (k === "iop") ctx.inactiveOpacity = isNaN(fv) ? 0.9 : fv
                    else if (k === "gin") ctx.gapsIn = isNaN(iv) ? 5 : iv
                    else if (k === "gout") ctx.gapsOut = isNaN(iv) ? 10 : iv
                    else if (k === "bsz") ctx.borderSize = isNaN(iv) ? 1 : iv
                    else if (k === "rob") ctx.resizeOnBorder = bv
                    else if (k === "tear") ctx.allowTearing = bv
                    else if (k === "sens") ctx.sensitivity = isNaN(fv) ? 0.45 : fv
                    else if (k === "sfac") ctx.scrollFactor = isNaN(fv) ? 0.4 : fv
                    else if (k === "rrate") ctx.repeatRate = isNaN(iv) ? 40 : iv
                    else if (k === "rdel") ctx.repeatDelay = isNaN(iv) ? 600 : iv
                    else if (k === "nscr") ctx.naturalScroll = bv
                    else if (k === "nlock") ctx.numlockDefault = bv
                    else if (k === "idim") ctx.idleDim = isNaN(iv) ? 1800 : iv
                    else if (k === "ilock") ctx.idleLock = isNaN(iv) ? 1200 : iv
                    else if (k === "ioff") ctx.idleOff = isNaN(iv) ? 2400 : iv
                    else if (k === "night") ctx.nightMode = isNaN(iv) ? 0 : Math.max(0, Math.min(2, iv))
                })
            }
        }
    }

    Timer {
        interval: ctx.cfg.refreshRate
        repeat: true
        running: ctx.Window.window ? ctx.Window.window.visible : false
        onTriggered: {
            procBriGet.running = true
            procMonInfo.running = true
        }
    }

    Timer {
        id: briThrottle
        interval: 60
        property int pending: -1
        onTriggered: {
            if (pending < 0) return
            Quickshell.execDetached(cmdSetBrightness(pending))
            pending = -1
        }
    }

    function cmdSedWrite(keyword, value, file) {
       const k = keyword.replace(/\./g, "\\.")
       return "sed -i -E 's/^(\\s*" + k + "\\s*=\\s*)[^,]+(,?)\\s*$/\\1" + value + "\\2/' \"" + file + "\""
    }

    function cmdSedWriteNested(section, keyword, value, file) {
        return "perl -i -0777 -pe 's/(\\b" + section + "\\s*=?\\s*\\{(?:[^{}]|\\{[^{}]*\\})*?\\b" + keyword + "\\s*=\\s*)[^,\\n]+(,?)/${1}" + value + "${2}/s' \"" + file + "\""
    }

    function cmdSetIdleTimeout(section, value) {
        return "sed -i '/" + section + "/{n;n;s/timeout\\s*=.*/timeout = " + value + "/}' \"" + ctx.idleConf + "\" && killall hypridle 2>/dev/null; hypridle & disown"
    }

    function cmdSetMonitorMode(name, res, hz) {
        return "hyprctl eval \"hl.monitor({ output = '" + name + "', mode = '" + res + "@" + hz + "', position = 'auto', scale = '1' })\""
    }

    function cmdSedMonitorMode(name, res, hz, file) {
        return ["bash", "set-monitor-mode", name, res + "@" + hz]
    }

    function cmdSetBrightness(val) {
        const briCache = Quickshell.env("HOME") + "/.cache/quickshell/brightness"
        return ["bash", "-c", "brightnessctl -d intel_backlight set " + val + "% && echo '" + val + ":silent' > \"" + briCache + "\""]
    }

    function refreshAll() {
        procBriGet.running = true
        procMonInfo.running = true
        procReadAll.running = true
    }

    function runCmd(cmd) {
        Quickshell.execDetached(["bash", "-c", cmd])
    }

    function hyprSetLive(path, value, file) {
        runCmd(cmdHyprEval(path, value))
       confOnly(path, value, file)
    }

    function confOnly(path, value, file) {
        const parts = path.split(":")
        const keyword = parts[parts.length - 1].trim()
        if (parts.length >= 3) {
            runCmd(cmdSedWriteNested(parts[parts.length - 2].trim(), keyword, value, file))
        } else {
            runCmd(cmdSedWrite(keyword, value, file))
        }
    }

    function setIdleTimeout(section, value) {
        runCmd(cmdSetIdleTimeout(section, value))
    }

    function setBrightness(v) {
        ctx.brightness = Math.max(1, Math.min(100, v))
        briThrottle.pending = ctx.brightness
        if (!briThrottle.running) briThrottle.start()
    }

    Timer {
        id: nightBusyReset
        interval: 250
        onTriggered: ctx._nightBusy = false
    }

    function setNight(target) {
        if (_nightBusy || ctx.nightMode === target) return
        _nightBusy = true
        ctx.nightMode = target
        if (target === 0) runCmd(ctx.cmds.nightDay)
        else if (target === 1) runCmd(ctx.cmds.nightEvening)
        else runCmd(ctx.cmds.nightNight)
        nightBusyReset.restart()
    }

    function selectMonitor(name) {
        const mon = ctx.monitors.find(function(m) { return m.name === name })
        if (mon) {
            ctx.monitorName = mon.name
            ctx.monitorRes = mon.res
            ctx.monitorHz = mon.hz
            ctx.stagedRes = ""
            ctx.stagedHz = 0
            ctx.loadModes()
        }
    }

    function loadModes() {
        if (!ctx.monitorName) return
        const cmd = "hyprctl -j monitors 2>/dev/null | jq -r '.[] | select(.name == \"" + ctx.monitorName + "\") | .availableModes[]' 2>/dev/null | sort -t@ -k2 -rn | uniq"
        procModes.command = ["bash", "-c", cmd]
        procModes.running = true
    }

    function getUnique(arr) {
        let u = {}
        let r = []
        for (let i = 0; i < arr.length; i++) {
            if (!u[arr[i]]) {
                r.push(arr[i])
                u[arr[i]] = true
            }
        }
        return r
    }

    function updateVisibleModes() {
        let vRes = []
        let vHz = []

        if (ctx.stagedRes !== "" && ctx.stagedHz === 0) {
            vRes = ctx.allModes.map(function(m) { return m.res })
            vHz = ctx.allModes.filter(function(m) { return m.res === ctx.stagedRes }).map(function(m) { return m.hz })
        } else if (ctx.stagedHz !== 0 && ctx.stagedRes === "") {
            vRes = ctx.allModes.filter(function(m) { return m.hz === ctx.stagedHz }).map(function(m) { return m.res })
            vHz = ctx.allModes.map(function(m) { return m.hz })
        } else {
            vRes = ctx.allModes.map(function(m) { return m.res })
            vHz = ctx.allModes.map(function(m) { return m.hz })
        }

        vRes = getUnique(vRes).sort(function(a, b) {
            var pa = a.split("x"); var pb = b.split("x")
            return (pb[0] * pb[1]) - (pa[0] * pa[1])
        })
        vHz = getUnique(vHz).sort(function(a, b) { return b - a })

        ctx.visibleResolutions = vRes
        ctx.visibleRefreshRates = vHz
    }

    function selectRes(r) {
        if (ctx.stagedRes === r) ctx.stagedRes = ""
        else ctx.stagedRes = r
        ctx.checkAndApply()
    }

    function selectHz(h) {
        if (ctx.stagedHz === h) ctx.stagedHz = 0
        else ctx.stagedHz = h
        ctx.checkAndApply()
    }

    function checkAndApply() {
        if (ctx.stagedRes !== "" && ctx.stagedHz !== 0) {
            runCmd(cmdSetMonitorMode(ctx.monitorName, ctx.stagedRes, ctx.stagedHz))
            Quickshell.execDetached(cmdSedMonitorMode(ctx.monitorName, ctx.stagedRes, ctx.stagedHz, ctx.hyprLua))
            
            ctx.monitorRes = ctx.stagedRes
            ctx.monitorHz = ctx.stagedHz
            ctx.monitors = ctx.monitors.map(function(m) {
                if (m.name === ctx.monitorName) { m.res = ctx.stagedRes; m.hz = ctx.stagedHz }
                return m
            })
            
            ctx.stagedRes = ""
            ctx.stagedHz = 0
            ctx.showModes = false
        }
        ctx.updateVisibleModes()
    }

    function confFileFor(flag) {
        if (flag === "l") return ctx.themeLua
        return ctx.hyprLua
    }

    function getFlagValue(prop) {
        return ctx[prop] !== undefined ? ctx[prop] : false
    }

    function setFlagValue(prop, val) {
        if (ctx[prop] !== undefined) ctx[prop] = val
    }
    
    function setVrr(v) {
        ctx.vrrMode = v
        hyprSetLive("misc:vrr", v, ctx.hyprLua)
    }
}
