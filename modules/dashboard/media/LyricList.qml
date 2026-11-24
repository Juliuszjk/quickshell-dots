import QtQuick
import Qt5Compat.GraphicalEffects
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../components" as Lib

// LyricList — the Media tab's lyrics mode, synced lyrics after Caelestia's: the
// line being sung is large and bright and kept in the middle, past lines are
// dimmer than the coming ones, the edges fade out. Clicking a synced line seeks
// there. Plain lyrics scroll by hand. Shows "Loading…" / "No lyrics found"
// otherwise. The scroll and the highlight ease on the Motion clock
// (SmoothedValue): ListView's highlight move and a ColorAnimation would redraw
// the drawer at 240 Hz on every line.

Item {
    id: root

    readonly property real fadePx:   60
    readonly property int  lineSize: 21
    readonly property int  bigSize:  26
    readonly property real fadeFrac: height > 0 ? Math.min(0.3, fadePx / height) : 0

    // Fade both edges
    layer.enabled: true
    layer.effect: OpacityMask {
        maskSource: Rectangle {
            width:  root.width
            height: root.height
            gradient: Gradient {
                GradientStop { position: 0;                 color: "transparent" }
                GradientStop { position: root.fadeFrac;     color: "black" }
                GradientStop { position: 1 - root.fadeFrac; color: "black" }
                GradientStop { position: 1;                 color: "transparent" }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible:        !Svc.Lyrics.hasLyrics
        text:           !Svc.Media.spotify ? "Nothing playing"
                      : Svc.Lyrics.loading ? "Loading lyrics…"
                      : Svc.Lyrics.failed ? (Svc.Lyrics._tries < Svc.Lyrics.retries ? "LRCLIB is busy, retrying…" : "LRCLIB is unavailable")
                      : "No lyrics found"
        font.family:    Theme.textFont
        font.pixelSize: 15
        color:          Theme.fgMuted
    }

    ListView {
        id: list
        anchors { fill: parent; leftMargin: 22; rightMargin: 22 }
        visible:  Svc.Lyrics.hasLyrics
        model:    Svc.Lyrics.lines
        spacing:  14
        // Room to centre the first and the last line
        topMargin:    Svc.Lyrics.synced ? height / 2 : root.fadePx
        bottomMargin: Svc.Lyrics.synced ? height / 2 : root.fadePx
        interactive:  !Svc.Lyrics.synced

        currentIndex: Svc.Lyrics.synced ? Svc.Lyrics.indexForTime(Svc.Media.spotify?.position ?? 0) : -1

        // The sung line in the middle (before the first one: the first line there)
        Lib.SmoothedValue {
            id: scroll
            target: {
                const item = list.currentItem ?? list.itemAtIndex(0)
                if (!item) return -list.topMargin
                return item.y + item.height / 2 - list.height / 2
            }
            epsilon: 0.5
        }
        Binding {
            target:   list
            property: "contentY"
            value:    scroll.value
            when:     Svc.Lyrics.synced
        }

        onModelChanged: Qt.callLater(() => {
            if (Svc.Lyrics.synced) scroll.jump()
            else list.positionViewAtBeginning()
        })

        delegate: Text {
            id: line
            required property string modelData
            required property int    index
            readonly property bool   current: ListView.isCurrentItem
            readonly property bool   past:    Svc.Lyrics.synced && list.currentIndex >= 0 && index < list.currentIndex
            readonly property bool   hovered: lineMouse.containsMouse && Svc.Lyrics.synced

            width:    ListView.view.width
            text:     modelData || "· · ·"
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            lineHeight: 1.1
            font.family:        Theme.textFont
            font.pixelSize:     Math.round(root.lineSize + (root.bigSize - root.lineSize) * glow.value)
            font.weight:        700
            font.letterSpacing: -0.2
            color: Qt.tint(Qt.alpha(Theme.fgMuted, hovered ? 0.7 : past ? 0.22 : 0.42), Qt.alpha(Theme.fgMain, glow.value))

            Lib.SmoothedValue { id: glow; target: line.current ? 1 : 0; duration: 200 }

            MouseArea {
                id: lineMouse
                anchors.fill: parent
                enabled:      Svc.Lyrics.synced
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked: if (Svc.Media.spotify?.canSeek) Svc.Media.spotify.position = Svc.Lyrics.timeForIndex(line.index)
            }
        }
    }
}
