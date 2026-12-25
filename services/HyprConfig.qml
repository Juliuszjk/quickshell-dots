pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// HyprConfig — paths of the Hyprland config files, the one shell helper that reads
// a value from them, and the writers used by Settings → Display.
// Reading: `getn SECTION KEY FILE` prints KEY from the `SECTION = { ... }` block of
// a Lua config (comments skipped, one nested level, one-line blocks too); prepend
// `getn` to a bash script, as Settings → Display and FocusMode do.
// Writing: setLive() applies a value now (hyprctl eval) and saves it to the file;
// writeConf() only saves it (for options that need a restart). Temporary overrides
// (GameMode, FocusMode) go through HyprOverrides.

Singleton {
    id: root

    // ── PATHS ─────────────────────────────────────────────────────────────────
    readonly property string dir:      Quickshell.env("HOME") + "/.config/hypr"
    readonly property string hyprLua:  root.dir + "/hyprland.lua"
    readonly property string themeLua: root.dir + "/theme.lua"
    readonly property string idleConf: root.dir + "/hypridle.conf"

    // ── READER ────────────────────────────────────────────────────────────────
    // KEY must start a line or follow `{` / `,`, so `new_render_scheduling` never
    // matches `render_scheduling`; the same pattern is used by sedWriteNested.
    readonly property string getn: (
        "getn() {\n"
      + "  perl -0777 -ne \x27BEGIN { ($s, $k) = splice(@ARGV, 0, 2) } s/--[^\\n]*//g;"
      + " print $1 if /\\b\\Q$s\\E\\s*=?\\s*\\{\\s*(?:(?:[^{}]|\\{[^{}]*\\})*?[\\n,])?"
      + "\\s*\\Q$k\\E\\s*=\\s*([^,\\s}]+)/s\x27"
      + " \"$1\" \"$2\" \"$3\" 2>/dev/null; }\n"
    )

    // ── WRITERS ───────────────────────────────────────────────────────────────
    // One at a time, newest command per `key` only: a dragged slider writes on every
    // move, and parallel rewrites of one file could end with an older value
    property var _queue: ({})
    function run(key, cmd) {
        root._queue[key] = cmd
        if (!writer.running) root._next()
    }
    function _next() {
        const key = Object.keys(root._queue)[0]
        if (key === undefined) return
        writer.command = ["bash", "-c", root._queue[key]]
        delete root._queue[key]
        writer.running = true
    }
    Process { id: writer; onExited: root._next() }

    // "decoration:blur:enabled", true → "decoration = { blur = { enabled = true } }"
    function luaNested(parts, value) {
        if (parts.length === 1) return parts[0] + " = " + value
        return parts[0] + " = { " + root.luaNested(parts.slice(1), value) + " }"
    }

    function evalCmd(path, value) {
        const parts  = path.split(":").map(p => p.trim())
        const luaVal = (typeof value === "boolean") ? (value ? "true" : "false") : value
        return "hyprctl eval \"hl.config({ " + root.luaNested(parts, luaVal) + " })\""
    }

    // Top-level `key = value,` line
    function sedWrite(keyword, value, file) {
        const k = keyword.replace(/\./g, "\\.")
        return "sed -i -E 's/^(\\s*" + k + "\\s*=\\s*)[^,]+(,?)\\s*$/\\1" + value + "\\2/' \"" + file + "\""
    }

    // Perl substitution for `key = value` inside a `section = { ... }` block
    // (multi-line or one-line); several can share one `perl -pe` pass
    function perlSubst(section, keyword, value) {
        return "s/(\\b" + section + "\\s*=?\\s*\\{\\s*(?:(?:[^{}]|\\{[^{}]*\\})*?[\\n,])?\\s*"
             + keyword + "\\s*=\\s*)[^,\\s}]+/${1}" + value + "/s"
    }

    function sedWriteNested(section, keyword, value, file) {
        return "perl -i -0777 -pe '" + root.perlSubst(section, keyword, value) + "' \"" + file + "\""
    }

    // "misc:vrr" and "decoration:blur:enabled" both write inside their innermost
    // section, so a key that repeats in other blocks (`enabled`) is never touched
    function writeConf(path, value, file) {
        const parts   = path.split(":").map(p => p.trim())
        const keyword = parts[parts.length - 1]
        root.run(path, parts.length >= 2 ? root.sedWriteNested(parts[parts.length - 2], keyword, value, file)
                                         : root.sedWrite(keyword, value, file))
    }

    function setLive(path, value, file) {
        root.run("live " + path, root.evalCmd(path, value))
        root.writeConf(path, value, file)
    }

    // A string option (layout, accel_profile…): single quotes for hyprctl eval
    // (it's inside a double-quoted shell argument), double quotes in the file
    function setLiveString(path, value, file) {
        root.run("live " + path, root.evalCmd(path, "'" + value + "'"))
        root.writeConf(path, '"' + value + '"', file)
    }

    // hypridle.conf: the `timeout` two lines below the "=== SECTION ===" marker
    function setIdleTimeout(section, value) {
        root.run(section, "sed -i '/" + section + "/{n;n;s/timeout\\s*=.*/timeout = " + value + "/}' \"" + root.idleConf + "\" && killall hypridle 2>/dev/null; setsid -f hypridle >/dev/null 2>&1")
    }

    // ── MONITOR ───────────────────────────────────────────────────────────────
    // mode: "2560x1600@240"; applied now and saved to hyprland.lua
    function setMonitorMode(output, mode) {
        Quickshell.execDetached(["hyprctl", "eval",
            "hl.monitor({ output = '" + output + "', mode = '" + mode + "', position = 'auto', scale = '1' })"])
        Quickshell.execDetached([Quickshell.shellDir + "/scripts/set-monitor-mode", output, mode])
    }
}
