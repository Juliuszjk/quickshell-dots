pragma Singleton
import QtQuick
import Quickshell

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
    function run(cmd) { Quickshell.execDetached(["bash", "-c", cmd]) }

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
        if (parts.length >= 2) root.run(root.sedWriteNested(parts[parts.length - 2], keyword, value, file))
        else                   root.run(root.sedWrite(keyword, value, file))
    }

    function setLive(path, value, file) {
        root.run(root.evalCmd(path, value))
        root.writeConf(path, value, file)
    }

    // A string option (layout, accel_profile…): single quotes for hyprctl eval
    // (it's inside a double-quoted shell argument), double quotes in the file
    function setLiveString(path, value, file) {
        root.run(root.evalCmd(path, "'" + value + "'"))
        root.writeConf(path, '"' + value + '"', file)
    }

    // hypridle.conf: the `timeout` two lines below the "=== SECTION ===" marker
    function setIdleTimeout(section, value) {
        root.run("sed -i '/" + section + "/{n;n;s/timeout\\s*=.*/timeout = " + value + "/}' \"" + root.idleConf + "\" && killall hypridle 2>/dev/null; hypridle & disown")
    }
}
