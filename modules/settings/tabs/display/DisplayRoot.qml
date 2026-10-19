import Quickshell
import Quickshell.Io
import QtQuick
import "../../../../services" as Svc

// DisplayRoot — shared state (`ctx`) for the Settings → Display tabs: the option
// maps the tabs render, the current Hyprland values read from the config files
// and hyprctl, and thin setters. Writing goes through the HyprConfig service,
// the monitor picker lives in MonitorModes, night light in NightLight.

Item {
    id: ctx

    readonly property string pathBase: Svc.HyprConfig.dir
    readonly property string hyprLua:  Svc.HyprConfig.hyprLua
    readonly property string themeLua: Svc.HyprConfig.themeLua
    readonly property string idleConf: Svc.HyprConfig.idleConf

    readonly property var cmds: ({
        get readAll() {
            const L = ctx.themeLua, I = ctx.hyprLua, D = ctx.idleConf
            const getn = Svc.HyprConfig.getn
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
        },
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
    readonly property int brightness: Svc.Brightness.percent
    readonly property int nightMode: Svc.NightLight.mode

    readonly property alias monitor: monitorModes

    MonitorModes {
        id:     monitorModes
        active: ctx.Window.window ? ctx.Window.window.visible : false
    }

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
                })
            }
        }
    }

    // ── SETTERS ───────────────────────────────────────────────────────────────
    function refreshAll() {
        monitorModes.refresh()
        procReadAll.running = true
    }

    function hyprSetLive(path, value, file)  { Svc.HyprConfig.setLive(path, value, file) }
    function confOnly(path, value, file)     { Svc.HyprConfig.writeConf(path, value, file) }
    function setIdleTimeout(section, value)  { Svc.HyprConfig.setIdleTimeout(section, value) }

    function setBrightness(v) {
        Svc.Brightness.set(v)
    }

    function setNight(target) {
        if (target !== ctx.nightMode) Svc.NightLight.set(target)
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
