import QtQuick
import "../../theme.js" as Theme

// SectionHeader — heading text in one of four sizes, so every settings page
// uses the same type scale:
//   "page"    28 bold   — page title (Wi-Fi, Bluetooth)
//   "title"   22 bold   — column title (Output Devices)
//   "section" 18 bold   — group inside a list (Known Networks), default
//   "label"   11 muted  — small caption above a group of rows (Night Light)

Text {
    property string variant: "section"

    readonly property bool _small: variant === "label"

    color:          _small ? Theme.fgMuted : Theme.fgMain
    opacity:        _small ? 0.8 : 1.0
    font.family:    Theme.textFont
    font.weight:    _small ? 700 : Font.Bold
    font.pixelSize: ({ page: 28, title: 22, section: 18, label: 11 })[variant] ?? 18
    elide:          Text.ElideRight
}
