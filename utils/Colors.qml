pragma Singleton
import QtQuick
import Quickshell
import "../theme.js" as Theme

// Colors — colours derived from theme.js that need real `color` values (alpha
// variants for the bar).

Singleton {
    id: root

    readonly property color bg: Qt.rgba(Qt.color(Theme.bgPanel).r, Qt.color(Theme.bgPanel).g, Qt.color(Theme.bgPanel).b, 0.80)
    readonly property color hoverPill: Qt.alpha(Theme.accent, 0.15)
    readonly property color hoverPillStrong: Qt.alpha(Theme.accent, 0.25)
}
