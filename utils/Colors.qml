pragma Singleton
import QtQuick
import Quickshell
import "../theme.js" as Theme

// Colors — colours derived from theme.js that need real `color` values. `bg` is
// the one fill of every shell surface (bar, Dashboard, OSD, popups, Spotlight,
// calendar, Settings): translucent, so Hyprland's blur shows through the same way
// everywhere.

Singleton {
    id: root

    readonly property color bg: Qt.alpha(Theme.bgCard, 0.88)
    readonly property color hoverPill: Qt.alpha(Theme.accent, 0.15)
    readonly property color hoverPillStrong: Qt.alpha(Theme.accent, 0.25)

    // USOS class types (calendar tile and window); theme.js has no tertiary, so
    // labs take accentRed
    function classColor(type) {
        return type === "lecture" ? Theme.accent
             : type === "classes" ? Theme.accentBlue
             : type === "lab"     ? Theme.accentRed
             : Theme.fgMuted
    }
}
