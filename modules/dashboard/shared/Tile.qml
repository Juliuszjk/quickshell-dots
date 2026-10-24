import QtQuick
import "../../../theme.js" as Theme

// Tile — rounded container for one block of the Dashboard grid (weather, clock,
// calendar…), a subtle fill on the drawer background like Caelestia's tiles.

Rectangle {
    radius: Theme.radiusOuter
    color:  Theme.subtleFill
}
