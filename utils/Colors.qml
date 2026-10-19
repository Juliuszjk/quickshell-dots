pragma Singleton
import QtQuick
import Quickshell
import "../theme.js" as Theme

// Colors — colours derived from theme.js that need real `color` values (alpha
// variants for the bar).

Singleton {
    id: root

    readonly property color bg: Qt.rgba(Qt.color(Theme.bgPanel).r, Qt.color(Theme.bgPanel).g, Qt.color(Theme.bgPanel).b, 0.80)
    readonly property color textPrimary: Theme.fgMain
    readonly property color textSecondary: Theme.fgMuted
    readonly property color accent: Theme.accent
    readonly property color activePill: Theme.accent
    readonly property color hoverSpotlight: Theme.hoverSpotlight
    readonly property color hoverPillG0: Qt.alpha(Theme.accent, 0.15)
    readonly property color hoverPillG1: Qt.alpha(Theme.accent, 0.25)
    readonly property color hoverPillG2: Qt.alpha(Theme.accent, 0.15)
}
