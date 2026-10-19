pragma Singleton
import QtQuick
import Quickshell

// HyprConfig — paths of the Hyprland config files, the one shell helper that reads
// a value from them, and the writers used by Settings → Display.
// Reading: `getn SECTION KEY FILE` prints KEY from the `SECTION = { ... }` block of
// a Lua config (comments skipped); prepend `getn` to a bash script, as Settings →
// Display and FocusMode do.
// Writing: setLive() applies a value now (hyprctl eval) and saves it to the file;
// writeConf() only saves it (for options that need a restart).

Singleton {
    id: root

    // ── PATHS ─────────────────────────────────────────────────────────────────
    readonly property string dir:      Quickshell.env("HOME") + "/.config/hypr"
    readonly property string hyprLua:  root.dir + "/hyprland.lua"
    readonly property string themeLua: root.dir + "/theme.lua"
    readonly property string idleConf: root.dir + "/hypridle.conf"

    // ── READER ────────────────────────────────────────────────────────────────
    readonly property string getn: (
        "getn() {\n"
      + "  awk -v s=\"$1\" -v k=\"$2\" \x27"
      + "/^[[:space:]]*#/{next}"
      + " $0~s\"[[:space:]]*=?[[:space:]]*\\\\{\" {b=1;next}"
      + " b&&/^[[:space:]]*\\\\}/{b=0}"
      + " b&&/^[[:space:]]*#/{next}"
      + " b&&$0~\"^[[:space:]]*\"k\"[[:space:]]*=\""
      + " {sub(/^[^=]+=[[:space:]]*/,\"\");gsub(/[[:space:],#].*/,\"\");print;exit}"
      + "\x27 \"$3\" 2>/dev/null; }\n"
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

    // `key = value` inside a `section = { ... }` block
    function sedWriteNested(section, keyword, value, file) {
        return "perl -i -0777 -pe 's/(\\b" + section + "\\s*=?\\s*\\{(?:[^{}]|\\{[^{}]*\\})*?\\b" + keyword + "\\s*=\\s*)[^,\\n]+(,?)/${1}" + value + "${2}/s' \"" + file + "\""
    }

    function writeConf(path, value, file) {
        const parts   = path.split(":")
        const keyword = parts[parts.length - 1].trim()
        if (parts.length >= 3) root.run(root.sedWriteNested(parts[parts.length - 2].trim(), keyword, value, file))
        else                   root.run(root.sedWrite(keyword, value, file))
    }

    function setLive(path, value, file) {
        root.run(root.evalCmd(path, value))
        root.writeConf(path, value, file)
    }

    // hypridle.conf: the `timeout` two lines below the "=== SECTION ===" marker
    function setIdleTimeout(section, value) {
        root.run("sed -i '/" + section + "/{n;n;s/timeout\\s*=.*/timeout = " + value + "/}' \"" + root.idleConf + "\" && killall hypridle 2>/dev/null; hypridle & disown")
    }
}
