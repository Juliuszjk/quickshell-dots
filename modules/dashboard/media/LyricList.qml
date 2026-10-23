import QtQuick
import Qt5Compat.GraphicalEffects
import "../../../services" as Svc
import "../../../theme.js" as Theme

// LyricList — scrolling lyrics after Caelestia's: the line being sung is
// highlighted and kept in the middle, the edges fade out. Clicking a synced line
// seeks there. Shows "Loading…" / "No lyrics found" otherwise.

Item {
    id: root

    readonly property real fade: 0.12

    // Fade both edges
    layer.enabled: true
    layer.effect: OpacityMask {
        maskSource: Rectangle {
            width:  root.width
            height: root.height
            gradient: Gradient {
                GradientStop { position: 0;             color: "transparent" }
                GradientStop { position: root.fade;     color: "black" }
                GradientStop { position: 1 - root.fade; color: "black" }
                GradientStop { position: 1;             color: "transparent" }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible:        !Svc.Lyrics.hasLyrics
        text:           Svc.Lyrics.loading ? "Loading lyrics…"
                      : Svc.Lyrics.failed ? (Svc.Lyrics._tries < Svc.Lyrics.retries ? "LRCLIB is busy, retrying…" : "LRCLIB is unavailable") : "No lyrics found"
        font.family:    Theme.textFont
        font.pixelSize: 14
        color:          Theme.fgMuted
    }

    ListView {
        id: list
        anchors.fill: parent
        visible:  Svc.Lyrics.hasLyrics
        model:    Svc.Lyrics.lines
        spacing:  8
        clip:     true
        interactive: !Svc.Lyrics.synced

        currentIndex: Svc.Lyrics.synced ? Svc.Lyrics.indexForTime(Svc.Media.active?.position ?? 0) : -1
        highlightRangeMode:      Svc.Lyrics.synced ? ListView.ApplyRange : ListView.NoHighlightRange
        highlightMoveDuration:   400
        highlightMoveVelocity:   -1
        preferredHighlightBegin: (height - (currentItem?.height ?? 0)) / 2
        preferredHighlightEnd:   (height + (currentItem?.height ?? 0)) / 2

        onModelChanged: Qt.callLater(() => list.positionViewAtIndex(Math.max(0, list.currentIndex), ListView.Center))

        delegate: Text {
            id: line
            required property string modelData
            required property int    index
            readonly property bool   current: ListView.isCurrentItem

            width:    ListView.view.width
            text:     modelData || "· · ·"
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            font.family:    Theme.textFont
            font.pixelSize: 14
            font.weight:    current ? 600 : 400
            color: current ? Theme.accent : lineMouse.containsMouse && Svc.Lyrics.synced ? Theme.fgMain : Theme.fgMuted
            opacity: current || !Svc.Lyrics.synced ? 1 : 0.6
            Behavior on color   { ColorAnimation  { duration: 200 } }
            Behavior on opacity { NumberAnimation { duration: 200 } }

            MouseArea {
                id: lineMouse
                anchors.fill: parent
                enabled:      Svc.Lyrics.synced
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked: if (Svc.Media.active?.canSeek) Svc.Media.active.position = Svc.Lyrics.timeForIndex(line.index)
            }
        }
    }
}
