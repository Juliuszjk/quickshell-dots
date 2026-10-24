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
                + "echo \"vrr:$(getn misc        vrr                  '" + I + "')\"\n"
                + "echo \"vfr:$(getn debug       vfr                  '" + I + "')\"\n"
                + "echo \"anim:$(getn animations  enabled              '" + L + "')\"\n"
                + "echo \"nrs:$(getn render      new_render_scheduling '" + I + "')\"\n"
                + "echo \"ds:$(getn render      direct_scanout       '" + I + "')\"\n"
                + "echo \"cm:$(getn render      cm_enabled           '" + I + "')\"\n"
                + "echo \"rpow:$(getn decoration rounding_power      '" + L + "')\"\n"
                + "echo \"srange:$(getn shadow   range                '" + L + "')\"\n"
                + "echo \"bsize:$(getn blur      size                 '" + L + "')\"\n"
                + "echo \"bpass:$(getn blur      passes               '" + L + "')\"\n"
                + "echo \"bvib:$(getn blur       vibrancy             '" + L + "')\"\n"
                + "echo \"bxray:$(getn blur      xray                 '" + L + "')\"\n"
                + "echo \"bpop:$(getn blur       popups               '" + L + "')\"\n"
                + "echo \"bspec:$(getn blur      special              '" + L + "')\"\n"
                + "echo \"layout:$(getn general  layout               '" + L + "')\"\n"
                + "echo \"psplit:$(getn dwindle  preserve_split       '" + I + "')\"\n"
                + "echo \"mstat:$(getn master    new_status           '" + I + "')\"\n"
                + "echo \"accel:$(getn input     accel_profile        '" + I + "')\"\n"
                + "echo \"slr:$(getn misc        allow_session_lock_restore '" + I + "')\"\n"
                + "echo \"fzs:$(getn xwayland    force_zero_scaling   '" + I + "')\"\n"
                + "echo \"foa:$(getn misc        focus_on_activate    '" + I + "')\"\n"
                + "echo \"mmd:$(getn misc        mouse_move_enables_dpms '" + I + "')\"\n"
                + "echo \"kmd:$(getn misc        key_press_enables_dpms '" + I + "')\"\n"
                + "echo \"sw:$(getn misc        enable_swallow       '" + I + "')\"\n"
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
                    else if (k === "ds") ctx.scanoutMode = isNaN(iv) ? 0 : iv
                    else if (k === "cm") ctx.colourManagement = bv
                    else if (k === "rpow") ctx.roundingPower = isNaN(fv) ? 2 : fv
                    else if (k === "srange") ctx.shadowRange = isNaN(iv) ? 4 : iv
                    else if (k === "bsize") ctx.blurSize = isNaN(iv) ? 5 : iv
                    else if (k === "bpass") ctx.blurPasses = isNaN(iv) ? 3 : iv
                    else if (k === "bvib") ctx.blurVibrancy = isNaN(fv) ? 0.17 : fv
                    else if (k === "bxray") ctx.blurXray = bv
                    else if (k === "bpop") ctx.blurPopups = bv
                    else if (k === "bspec") ctx.blurSpecial = bv
                    else if (k === "psplit") ctx.preserveSplit = bv
                    else if (k === "slr") ctx.lockRestore = bv
                    else if (k === "layout") ctx.layoutMode = Math.max(0, ctx.layoutsMap.findIndex(m => m.name === ctx.unquote(sv)))
                    else if (k === "mstat") ctx.newStatus = Math.max(0, ctx.newStatusMap.findIndex(m => m.name === ctx.unquote(sv)))
                    else if (k === "accel") ctx.accelMode = Math.max(0, ctx.accelMap.findIndex(m => m.name === ctx.unquote(sv)))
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
