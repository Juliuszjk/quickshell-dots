import QtQuick

// Commands — command prefixes, help catalogue, and global search limits for Spotlight.
// parsePrefix() recognises a typed prefix ("/w ", "w/", "= ", "? ", "timer ").
Item {
    id: root

    readonly property string cmdApp:     "a"
    readonly property string cmdClip:    "c"
    readonly property string cmdWin:     "w"
    readonly property string cmdKill:    "k"
    readonly property string cmdSsh:     "ssh"
    readonly property string cmdTrans:   "t"
    readonly property string cmdDef:     "def"
    readonly property string cmdWeb:     "g"
    readonly property string cmdPower:   "p"
    readonly property string cmdTools:   "x"
    readonly property string cmdHelp:    "h"
    readonly property string cmdEmoji:   "e"
    readonly property string cmdWeather: "weather"
    readonly property string cmdGif:     "gif"
    readonly property string cmdTimer:   "timer"
    readonly property string cmdSw:      "stopwatch"
    readonly property string cmdAlarm:   "alarm"
    readonly property string cmdWebApp:  "webapp"
    readonly property string cmdResume:  "resume"

    readonly property var allCmds: [
        cmdApp, cmdClip, cmdWin, cmdKill, cmdSsh,
        cmdTrans, cmdDef, cmdWeb, cmdPower, cmdTools, cmdHelp,
        cmdEmoji, cmdWeather, cmdGif, cmdTimer, cmdSw, cmdAlarm, cmdWebApp, cmdResume
    ]

    // One glyph per mode: the search field shows it, the help list reuses it
    readonly property var modeIcons: ({
        "calc":       "󰪚",
        [cmdApp]:     "󰀲",
        [cmdClip]:    "󰅍",
        [cmdWin]:     "󰖲",
        [cmdKill]:    "󰒓",
        [cmdSsh]:     "󰣀",
        [cmdTrans]:   "󰊿",
        [cmdDef]:     "",
        [cmdWeb]:     "󰖟",
        [cmdPower]:   "󰐥",
        [cmdTools]:   "󰦬",
        [cmdHelp]:    "󰋖",
        [cmdEmoji]:   "󰱨",
        [cmdWeather]: "󰖐",
        [cmdGif]:     "󰵸",
        [cmdTimer]:   "󰔟",
        [cmdSw]:      "󰔛",
        [cmdAlarm]:   "󰀠",
        [cmdWebApp]:  "󰏌",
        [cmdResume]:  "󰭹"
    })

    function iconFor(mode) { return root.modeIcons[mode] ?? "" }

    readonly property var globalLimits: ({
        power:     3,
        tools:     2,
        ssh:       2,
        windows:   3,
        apps:      5,
        emojis:    3,
        appsEmpty: 8,
        claude:    4
    })

    readonly property var helpItems: [
        { name: "Applications", iconText: modeIcons[cmdApp],        action: "/" + cmdApp     + " ", desc: "Search and launch apps (/"     + cmdApp     + " name)"     },
        { name: "Power",        iconText: modeIcons[cmdPower],      action: "/" + cmdPower   + " ", desc: "Power options and lock (/"     + cmdPower   + ")"           },
        { name: "Tools",        iconText: modeIcons[cmdTools],      action: "/" + cmdTools   + " ", desc: "OCR, colour picker, send to phone, T7 backup (/" + cmdTools + ")" },
        { name: "Web App",      iconText: modeIcons[cmdWebApp],     action: "/" + cmdWebApp  + " ", desc: "Open a site as an app window, with history (web claude.ai)" },
        { name: "Claude",       iconText: modeIcons[cmdResume],     action: "/" + cmdResume  + " ", desc: "Continue a Claude Code conversation in its folder (/" + cmdResume + " gta)" },
        { name: "Calculator",   iconText: modeIcons["calc"],        action: "= ",                   desc: "Math calculations (= 2+2*2)"                                },
        { name: "Clipboard",    iconText: modeIcons[cmdClip],       action: "/" + cmdClip    + " ", desc: "Clipboard history (clipboard, /" + cmdClip + " text)"        },
        { name: "Windows",      iconText: modeIcons[cmdWin],        action: "/" + cmdWin     + " ", desc: "Switch open windows (/"        + cmdWin     + " name)"      },
        { name: "Translate",    iconText: modeIcons[cmdTrans],      action: "/" + cmdTrans   + " ", desc: "Auto-detect translate (translate, /" + cmdTrans + " word)"  },
        { name: "Dictionary",   iconText: modeIcons[cmdDef],        action: "/" + cmdDef     + " ", desc: "English dictionary (/"         + cmdDef     + " word)"      },
        { name: "Emoji",        iconText: modeIcons[cmdEmoji],      action: "/" + cmdEmoji   + " ", desc: "Search emojis (emoji, /"     + cmdEmoji   + " heart)"     },
        { name: "Processes",    iconText: modeIcons[cmdKill],       action: "/" + cmdKill    + " ", desc: "Search and kill process (/"    + cmdKill    + " discord)"   },
        { name: "Web Search",   iconText: modeIcons[cmdWeb],        action: "?",                   desc: "Quick web search (? linux)"                                 },
        { name: "SSH",          iconText: modeIcons[cmdSsh],        action: "/" + cmdSsh     + " ", desc: "SSH connect ("               + cmdSsh     + " server)"    },
        { name: "Weather",      iconText: modeIcons[cmdWeather],    action: "/" + cmdWeather,       desc: "Full forecast ("             + cmdWeather + ")"           },
        { name: "Stickers",     iconText: modeIcons[cmdGif],        action: "/" + cmdGif     + " ", desc: "Reaction GIFs, copied as a file (" + cmdGif + " cat)"    },
        { name: "Timer",        iconText: modeIcons[cmdTimer],      action: "/" + cmdTimer   + " ", desc: "Countdowns and presets (timer 4m tea)"                    },
        { name: "Stopwatch",    iconText: modeIcons[cmdSw],         action: "/" + cmdSw,            desc: "Stopwatch with laps (stopwatch, /sw)"                     },
        { name: "Alarm",        iconText: modeIcons[cmdAlarm],      action: "/" + cmdAlarm   + " ", desc: "Alarms at a time, once or on days (alarm 7:30 mon-fri)"   }
    ]

    readonly property var skinTones: [
        { suffix: "",   name: "Default"      },
        { suffix: "🏻", name: "Light"        },
        { suffix: "🏼", name: "Medium-Light" },
        { suffix: "🏽", name: "Medium"       },
        { suffix: "🏾", name: "Medium-Dark"  },
        { suffix: "🏿", name: "Dark"         }
    ]

    readonly property var skinToneBlacklist: ["arrow", "triangle", "polygon", "magnifying", "chart"]
    readonly property var skinToneWhitelist: ["hand", "thumb", "finger", "fist", "wave", "clap", "pray", "muscle", "peace", "vulcan", "shaka", "nail polish"]

    // ── PREFIX PARSING ────────────────────────────────────────────────────────
    // Whole words that enter a mode without a slash: "timer " / "timer 4m tea" at
    // once, a bare "timer" through wordCommand() after a typing pause (Content.qml),
    // so "timers" still searches apps. Letters, "def", "power", "help" and the like
    // stay slash-only: they would swallow searches or app names ("Help", "Power …")
    readonly property var wordCmds: ({
        timer:     cmdTimer,
        stopwatch: cmdSw,
        alarm:     cmdAlarm,
        weather:   cmdWeather,
        gif:       cmdGif,
        clipboard: cmdClip,
        translate: cmdTrans,
        emoji:     cmdEmoji,
        ssh:       cmdSsh,
        web:       cmdWebApp,
        webapp:    cmdWebApp,
        resume:    cmdResume
    })

    // { mode, prefix, payload } when `t` is exactly a command word, else null
    function wordCommand(t) {
        if (!Object.prototype.hasOwnProperty.call(wordCmds, t)) return null
        return { mode: wordCmds[t], prefix: t + " ", payload: "" }
    }

    // A command that a longer one starts with ("g" → "gif"); "/w", "/t" and "/a"
    // stay instant for windows, translate and apps ("/timer" pasted, "timer " or
    // "timer/" still work, likewise for "alarm")
    function isAmbiguous(c) { return c !== cmdWin && c !== cmdTrans && c !== cmdApp && allCmds.some(o => o !== c && o.startsWith(c)) }

    // { mode, prefix, payload } when `t` starts with a command prefix, else null
    function parsePrefix(t) {
        // "sw" only with a slash, a bare "sw" would swallow app names ("Sword x Staff")
        const sp = t.indexOf(" ")
        if (sp > 0) {
            const w = wordCommand(t.substring(0, sp))
            if (w) return { mode: w.mode, prefix: w.prefix, payload: t.substring(sp + 1) }
        }
        if (t === "/sw" || t.startsWith("sw/"))
            return { mode: cmdSw, prefix: t.substring(0, 3), payload: t.substring(3) }
        if (t === "=")          return { mode: "calc", prefix: "=",  payload: "" }
        if (t.startsWith("= ")) return { mode: "calc", prefix: "= ", payload: t.substring(2) }
        if (t === "?")          return { mode: cmdWeb, prefix: "?",  payload: "" }
        if (t.startsWith("? ")) return { mode: cmdWeb, prefix: "? ", payload: t.substring(2) }
        for (const c of allCmds) {
            const slash  = "/" + c
            const slashS = "/" + c + " "
            const back   = c + "/"
            if (t === slash && !isAmbiguous(c)) return { mode: c, prefix: slash,  payload: "" }
            if (t.startsWith(slashS))            return { mode: c, prefix: slashS, payload: t.substring(slashS.length) }
            if (t.startsWith(back))              return { mode: c, prefix: back,   payload: t.substring(back.length) }
        }
        // "/g" waits while "/gif" can still be typed, then takes the extra letters
        // as its query ("/gx" → "g", "x")
        for (const c of allCmds) {
            const slash = "/" + c
            if (!isAmbiguous(c) || !t.startsWith(slash) || t === slash) continue
            if (allCmds.some(o => o.startsWith(t.substring(1)))) return null
            return { mode: c, prefix: slash, payload: t.substring(slash.length) }
        }
        return null
    }
}
