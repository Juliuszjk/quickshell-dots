import QtQuick
import "../../../theme.js" as Theme

// DictationWave — the dictation level as a row of rounded bars scrolling to
// the left, newest on the right (the bar pill's and the card's waveform). It
// draws `hist` (0..1 samples, newest last, from modules/dictation) and so only
// changes when a sample is added.

Item {
    id: root

    property var   hist:  []
    property int   barW:  3
    property int   gap:   2
    property color color: Theme.accent

    readonly property int count: Math.max(0, Math.floor((width + gap) / (barW + gap)))

    Repeater {
        model: root.count
        Rectangle {
            required property int index
            readonly property real v: root.hist[root.hist.length - root.count + index] ?? 0
            x:      index * (root.barW + root.gap)
            width:  root.barW
            height: Math.max(root.barW, v * root.height)
            y:      (root.height - height) / 2
            radius: root.barW / 2
            color:  root.color
        }
    }
}
