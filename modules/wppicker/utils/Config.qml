pragma Singleton

import QtQuick
import Quickshell

// Config — wallpaper picker paths and the awww transition.

Singleton {
    readonly property string symlinkPath:     Quickshell.env("HOME") + "/.config/hypr/current_wallpaper"
    readonly property string swwwTransition:  "--transition-fps 60 --transition-step 90 --transition-type grow --transition-pos 0.5,0.5"
    readonly property string indexScript:     Quickshell.shellDir + "/scripts/wp-index"
    readonly property string indexFile:       (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache")
                                              + "/quickshell/wppicker/index.json"
    // The applied wallpaper's schemes, read by Settings → Quickshell → colours
    readonly property string cacheColorsFile: Quickshell.env("HOME") + "/.cache/quickshell/wppicker-colors.json"
    readonly property string wpNamespace:     "wppicker"
}
