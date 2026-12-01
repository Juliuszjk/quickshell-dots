import QtQuick
import "../../../theme.js" as Theme

// NowLine — the current time across a day column or timeline: a 2 px accent line
// with a dot at its start.

Rectangle {
    height: 2
    radius: 1
    color:  Theme.accent
    z:      3

    Rectangle {
        x: -4; y: -3
        width: 8; height: 8; radius: 4
        color: Theme.accent
    }
}
