pragma Singleton

import QtQuick
import Quickshell

// Config — wallpaper picker paths and the awww transition.

Singleton {
    readonly property string symlinkPath:    Quickshell.env("HOME") + "/.config/hypr/current_wallpaper"
    readonly property string colorsScript:   Quickshell.shellDir + "/utils/scripts/wp-source-colors.sh"
    readonly property string swwwTransition: "--transition-fps 60 --transition-step 90 --transition-type grow --transition-pos 0.5,0.5"
    readonly property string colorsTmpFile:  (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/wppicker-colors.json"
    readonly property string cacheColorsFile: Quickshell.env("HOME") + "/.cache/quickshell/wppicker-colors.json"
    readonly property string wpNamespace:    "wppicker"
}
