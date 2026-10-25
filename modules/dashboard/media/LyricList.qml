import QtQuick
import Qt5Compat.GraphicalEffects
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../components" as Lib

// LyricList — scrolling lyrics after Caelestia's: the line being sung is
// highlighted and kept in the middle, the edges fade out. Clicking a synced line
// seeks there. Shows "Loading…" / "No lyrics found" otherwise. The scroll and
// the highlight ease on the Motion clock (SmoothedValue): ListView's highlight
// move and a ColorAnimation would redraw the drawer at 240 Hz on every line.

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

        // The sung line in the middle, as far as the ends of the list allow
        Lib.SmoothedValue {
            id: scroll
            target: {
                const item = list.currentItem
                if (!item) return list.originY
                const centred = item.y + item.height / 2 - list.height / 2
                return Math.max(list.originY, Math.min(centred, list.originY + list.contentHeight - list.height))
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

            width:    ListView.view.width
            text:     modelData || "· · ·"
            wrapMode: Text.WrapAtWordBoundaryOrAnywhere
            font.family:    Theme.textFont
            font.pixelSize: 14
            font.weight:    current ? 600 : 400
            color:   Qt.tint(lineMouse.containsMouse && Svc.Lyrics.synced ? Theme.fgMain : Theme.fgMuted,
                             Qt.alpha(Theme.accent, glow.value))
            opacity: Svc.Lyrics.synced ? 0.6 + 0.4 * glow.value : 1

            Lib.SmoothedValue { id: glow; target: line.current ? 1 : 0; duration: 200 }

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
