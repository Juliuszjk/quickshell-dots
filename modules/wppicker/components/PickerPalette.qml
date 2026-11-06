import QtQuick
import "../../../theme.js" as Theme

// PickerPalette — the picker's own colours: the previewed matugen scheme while one
// is known, the shell theme otherwise. The picker recolours itself with the
// scheme the Enter key would apply; the rest of the shell changes only then.

QtObject {
    id: root

    property var palette: null    // one scheme from the index (theme.js key names)

    property color bg:         Qt.alpha(palette ? palette.bgCard : Theme.bgCard, 0.88)
    property color bgItem:     palette ? palette.bgItem     : Theme.bgItem
    property color border:     palette ? Qt.alpha(palette.outline, 0.5) : Theme.border
    property color accent:     palette ? palette.accent     : Theme.accent
    property color accentBlue: palette ? palette.accentBlue : Theme.accentBlue
    property color fgMain:     palette ? palette.fgMain     : Theme.fgMain
    property color fgMuted:    palette ? palette.fgMuted    : Theme.fgMuted
    property color fgOnAccent: palette ? palette.fgOnAccent : Theme.fgOnAccent

    Behavior on bg         { ColorAnimation { duration: 260 } }
    Behavior on bgItem     { ColorAnimation { duration: 260 } }
    Behavior on border     { ColorAnimation { duration: 260 } }
    Behavior on accent     { ColorAnimation { duration: 260 } }
    Behavior on accentBlue { ColorAnimation { duration: 260 } }
    Behavior on fgMain     { ColorAnimation { duration: 260 } }
    Behavior on fgMuted    { ColorAnimation { duration: 260 } }
    Behavior on fgOnAccent { ColorAnimation { duration: 260 } }
}
