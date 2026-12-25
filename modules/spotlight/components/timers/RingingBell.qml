import QtQuick
import "../../../../theme.js" as Theme

// RingingBell — a bell that wiggles in the first 40 % of each `phase` (0 → 1).

Text {
    property real phase: 0

    text:           "󰂞"
    font.family:    Theme.iconFont
    font.pixelSize: 26
    color:          Theme.accent
    rotation: {
        const k = [[0, 0], [0.08, 16], [0.16, -14], [0.24, 10], [0.32, -6], [0.40, 0]]
        for (let i = 1; i < k.length; i++)
            if (phase < k[i][0])
                return k[i - 1][1] + (k[i][1] - k[i - 1][1]) * (phase - k[i - 1][0]) / (k[i][0] - k[i - 1][0])
        return 0
    }
}
