import Quickshell
import Quickshell.Io
import QtQuick
import "../../../../services" as Svc

// DisplayRoot — shared state (`ctx`) for the Settings → Display tabs: the option
// maps the tabs render, the current Hyprland values read from the config files,
// and thin setters. Writing goes through the HyprConfig service,
// the monitor picker lives in MonitorModes, night light in NightLight.
// Every value is read from the config files (not hyprctl); GameMode and FocusMode
// write there too (HyprOverrides), so the tabs re-read after each of their writes.

Item {
    id: ctx

    readonly property string hyprLua:  Svc.HyprConfig.hyprLua
    readonly property string themeLua: Svc.HyprConfig.themeLua
    readonly property string idleConf: Svc.HyprConfig.idleConf

    // Every option read from the config files: the property here, its section and key.
    // With `map` the property is an index into that list, looked up by `name`
    readonly property var options: [
        { prop: "gapsIn",           at: "general gaps_in",                      file: ctx.themeLua },
        { prop: "gapsOut",          at: "general gaps_out",                     file: ctx.themeLua },
        { prop: "borderSize",       at: "general border_size",                  file: ctx.themeLua },
        { prop: "resizeOnBorder",   at: "general resize_on_border",             file: ctx.themeLua },
        { prop: "allowTearing",     at: "general allow_tearing",                file: ctx.themeLua },
        { prop: "rounding",         at: "decoration rounding",                  file: ctx.themeLua },
        { prop: "activeOpacity",    at: "decoration active_opacity",            file: ctx.themeLua },
        { prop: "inactiveOpacity",  at: "decoration inactive_opacity",          file: ctx.themeLua },
        { prop: "shadowOn",         at: "shadow enabled",                       file: ctx.themeLua },
        { prop: "blurOn",           at: "blur enabled",                         file: ctx.themeLua },
        { prop: "sensitivity",      at: "input sensitivity",                    file: ctx.hyprLua },
        { prop: "repeatRate",       at: "input repeat_rate",                    file: ctx.hyprLua },
        { prop: "repeatDelay",      at: "input repeat_delay",                   file: ctx.hyprLua },
        { prop: "numlockDefault",   at: "input numlock_by_default",             file: ctx.hyprLua },
        { prop: "naturalScroll",    at: "touchpad natural_scroll",              file: ctx.hyprLua },
        { prop: "scrollFactor",     at: "touchpad scroll_factor",               file: ctx.hyprLua },
        { prop: "vrrMode",          at: "misc vrr",                             file: ctx.hyprLua },
        { prop: "vfr",              at: "debug vfr",                            file: ctx.hyprLua },
        { prop: "animationsOn",     at: "animations enabled",                   file: ctx.themeLua },
        { prop: "newRenderSched",   at: "render new_render_scheduling",         file: ctx.hyprLua },
        { prop: "scanoutMode",      at: "render direct_scanout",                file: ctx.hyprLua },
        { prop: "colourManagement", at: "render cm_enabled",                    file: ctx.hyprLua },
        { prop: "roundingPower",    at: "decoration rounding_power",            file: ctx.themeLua },
        { prop: "shadowRange",      at: "shadow range",                         file: ctx.themeLua },
        { prop: "blurSize",         at: "blur size",                            file: ctx.themeLua },
        { prop: "blurPasses",       at: "blur passes",                          file: ctx.themeLua },
        { prop: "blurVibrancy",     at: "blur vibrancy",                        file: ctx.themeLua },
        { prop: "blurXray",         at: "blur xray",                            file: ctx.themeLua },
        { prop: "blurPopups",       at: "blur popups",                          file: ctx.themeLua },
        { prop: "blurSpecial",      at: "blur special",                         file: ctx.themeLua },
        { prop: "layoutMode",       at: "general layout",                       file: ctx.themeLua, map: ctx.layoutsMap },
        { prop: "preserveSplit",    at: "dwindle preserve_split",               file: ctx.hyprLua },
        { prop: "newStatus",        at: "master new_status",                    file: ctx.hyprLua, map: ctx.newStatusMap },
        { prop: "accelMode",        at: "input accel_profile",                  file: ctx.hyprLua, map: ctx.accelMap },
        { prop: "lockRestore",      at: "misc allow_session_lock_restore",      file: ctx.hyprLua },
        { prop: "forceZeroScaling", at: "xwayland force_zero_scaling",          file: ctx.hyprLua },
        { prop: "focusOnActivate",  at: "misc focus_on_activate",               file: ctx.hyprLua },
        { prop: "mouseDpms",        at: "misc mouse_move_enables_dpms",         file: ctx.hyprLua },
        { prop: "keyDpms",          at: "misc key_press_enables_dpms",          file: ctx.hyprLua },
        { prop: "swallowing",       at: "misc enable_swallow",                  file: ctx.hyprLua }
    ]
    // hypridle.conf: the `timeout` under each "=== SECTION ===" marker
    readonly property var idleOptions: ({ idleDim: "MONITOR DIM", idleLock: "LOCKSCREEN", idleOff: "TURN OFF SCREEN" })

    readonly property string readAll: Svc.HyprConfig.getn
        + "geti() { grep -A3 \"=== $1 ===\" '" + ctx.idleConf + "' | grep -oP '(?<=timeout = )\\d+' | head -1; }\n"
        + options.map(o => `echo "${o.prop}:$(getn ${o.at} '${o.file}')"`).join("\n") + "\n"
        + Object.keys(idleOptions).map(p => `echo "${p}:$(geti '${idleOptions[p]}')"`).join("\n")

    readonly property var nightModesMap: [
        { l: "Day", i: "󰖨", v: 0 },
        { l: "Evening", i: "󰆉", v: 1 },
        { l: "Night", i: "󰖔", v: 2 }
    ]
    // direct_scanout: 2 = only for content that says it's a game (no video flicker)
    readonly property var scanoutModesMap: [
        { l: "Off", i: "󰖲", v: 0 },
        { l: "Always", i: "󰍹", v: 1 },
        { l: "Games", i: "󰊗", v: 2 }
    ]
    readonly property var layoutsMap: [
        { l: "Dwindle", i: "󰯌", v: 0, name: "dwindle" },
        { l: "Master", i: "󰨝", v: 1, name: "master" }
    ]
    readonly property var newStatusMap: [
        { l: "Master", i: "󰨝", v: 0, name: "master" },
        { l: "Slave", i: "󰖲", v: 1, name: "slave" },
        { l: "Inherit", i: "󰀁", v: 2, name: "inherit" }
    ]
    readonly property var accelMap: [
        { l: "Flat", i: "󰍽", v: 0, name: "flat" },
        { l: "Adaptive", i: "󰓅", v: 1, name: "adaptive" }
    ]
    readonly property var vrrModesMap: [
        { l: "Off", i: "󰒿", v: 0 },
        { l: "Always", i: "󰑖", v: 1 },
        { l: "Fullscreen", i: "󰍹", v: 2 }
    ]
    readonly property var perfFlagsMap: [
        { p: "debug:vfr", live: true, f: "h", icon: "󱐋", label: "Variable Frame Rate", desc: "Lowers GPU usage when idle", prop: "vfr" },
        { p: "animations:enabled", live: true, f: "l", icon: "󰏘", label: "Animations", desc: "Window & workspace animations", prop: "animationsOn" },
        { p: "decoration:blur:enabled", live: true, f: "l", icon: "󰊠", label: "Blur", desc: "Frosted glass effect behind windows", prop: "blurOn" },
        { p: "decoration:shadow:enabled", live: true, f: "l", icon: "󰔎", label: "Shadows", desc: "Drop shadow underneath windows", prop: "shadowOn" },
        { p: "render:new_render_scheduling", live: false, f: "h", icon: "󰓧", label: "New Render Scheduling", desc: "Better frame pacing — needs restart", prop: "newRenderSched" },
        { p: "render:cm_enabled", live: true, f: "h", icon: "󰏘", label: "Colour Management", desc: "Wide-gamut / HDR colour handling", prop: "colourManagement" }
    ]
    readonly property var blurFlagsMap: [
        { p: "decoration:blur:xray", f: "l", live: true, icon: "󰌨", label: "Blur X-ray", desc: "Floating windows blur only the wallpaper", prop: "blurXray" },
        { p: "decoration:blur:popups", f: "l", live: true, icon: "󱂬", label: "Blur Popups", desc: "Menus and tooltips get blur too", prop: "blurPopups" },
        { p: "decoration:blur:special", f: "l", live: true, icon: "󰓒", label: "Blur Special Workspace", desc: "Blur behind the scratchpad", prop: "blurSpecial" }
    ]
    readonly property var lookFlagsMap: [
        { p: "general:resize_on_border", f: "l", live: true, icon: "󰁌", label: "Resize on Border", desc: "Drag borders/gaps to resize windows", prop: "resizeOnBorder" },
        { p: "general:allow_tearing", f: "l", live: true, icon: "󰎁", label: "Allow Tearing", desc: "Screen tearing for lower latency", prop: "allowTearing" }
    ]
    readonly property var layoutFlagsMap: [
        { p: "dwindle:preserve_split", f: "i", live: true, icon: "󰯌", label: "Preserve Split", desc: "A split keeps its direction when windows move", prop: "preserveSplit" }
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
        { p: "misc:enable_swallow", live: true, icon: "󰆣", label: "Window Swallowing", desc: "Terminal hides when spawning app", prop: "swallowing" },
        { p: "misc:allow_session_lock_restore", live: true, icon: "󰝳", label: "Lock Screen Takeover", desc: "Another locker (hyprlock) may take over if the lock screen dies", prop: "lockRestore" }
    ]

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
    property int  scanoutMode: 0
    property bool colourManagement: false
    property real roundingPower: 2
    property int  shadowRange: 4
    property int  blurSize: 5
    property int  blurPasses: 3
    property real blurVibrancy: 0.17
    property bool blurXray: true
    property bool blurPopups: true
    property bool blurSpecial: false
    property int  layoutMode: 0       // index into layoutsMap
    property bool preserveSplit: true
    property int  newStatus: 0        // index into newStatusMap
    property int  accelMode: 0        // index into accelMap
    property bool lockRestore: false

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

    Connections {
        target: Svc.HyprOverrides
        function onWritten() { procReadAll.running = true }
    }

    Process {
        id: procReadAll
        running: false
        command: ["bash", "-c", ctx.readAll]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const line of text.trim().split("\n")) {
                    const i = line.indexOf(":"), prop = line.slice(0, i), raw = line.slice(i + 1).trim()
                    const map = ctx.options.find(o => o.prop === prop)?.map
                    if (map)                               ctx[prop] = Math.max(0, map.findIndex(m => m.name === ctx.unquote(raw)))
                    else if (typeof ctx[prop] === "boolean") ctx[prop] = raw === "1" || raw === "true"
                    else if (!isNaN(parseFloat(raw)))      ctx[prop] = parseFloat(raw)   // missing: the default stays
                }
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

    function unquote(s) { return String(s).trim().replace(/^["']|["']$/g, "") }

    function setScanout(v) {
        ctx.scanoutMode = v
        hyprSetLive("render:direct_scanout", v, ctx.hyprLua)
    }
    function setLayout(v) {
        ctx.layoutMode = v
        Svc.HyprConfig.setLiveString("general:layout", ctx.layoutsMap[v].name, ctx.themeLua)
    }
    function setNewStatus(v) {
        ctx.newStatus = v
        Svc.HyprConfig.setLiveString("master:new_status", ctx.newStatusMap[v].name, ctx.hyprLua)
    }
    function setAccel(v) {
        ctx.accelMode = v
        Svc.HyprConfig.setLiveString("input:accel_profile", ctx.accelMap[v].name, ctx.hyprLua)
    }
}
