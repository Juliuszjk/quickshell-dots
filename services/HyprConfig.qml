pragma Singleton
import QtQuick
import Quickshell

// HyprConfig — paths of the Hyprland config files and the one shell helper that
// reads a value from them. `getn SECTION KEY FILE` prints KEY from the
// `SECTION = { ... }` block of a Lua config (comments skipped). Prepend `getn`
// to a bash script, as Settings → Display and FocusMode do.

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
}
