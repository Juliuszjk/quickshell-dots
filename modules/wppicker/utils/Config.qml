pragma Singleton

import QtQuick
import Quickshell

// Config — wallpaper picker paths and the awww transition.

Singleton {
    readonly property string symlinkPath:     Quickshell.env("HOME") + "/.config/hypr/current_wallpaper"
    // No transition: the picker draws its own (ApplyFx) and ends on the same picture
    readonly property string swwwTransition:  "--transition-type none"
    readonly property string indexScript:     Quickshell.shellDir + "/scripts/wp-index"
    readonly property string indexFile:       (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache")
                                              + "/quickshell/wppicker/index.json"
    // The applied wallpaper's schemes, read by Settings → Quickshell → colours
    readonly property string cacheColorsFile: Quickshell.env("HOME") + "/.cache/quickshell/wppicker-colors.json"
    readonly property string wpNamespace:     "wppicker"
}
