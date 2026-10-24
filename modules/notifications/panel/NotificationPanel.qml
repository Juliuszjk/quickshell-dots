import QtQuick
import ".."
import "../../../theme.js" as Theme
import "../../../services" as Svc

// NotificationPanel — the popups in the merged bar styles: a surface that grows
// down out of the bar's right block. The Bar places it and BarBackground draws
// its shape (`panelH`) as part of the bar's own path, so it springs out of the
// bar (with a wobble in "liquid"). Rows pour in once the surface has room for
// them; up to four are shown, with a header from two on. While a bar dropdown
// is open (`suppressed`) the surface folds away and the countdowns wait.

Item {
    id: root

    property bool active:     true
    property bool suppressed: false

    readonly property int preferredW: 340
    readonly property int pad:        8
    readonly property int headerH:    34
    readonly property int gap:        6
    readonly property int maxShown:   4

    readonly property bool liquid: Svc.BarStyle.style === "liquid"

    property var  heights:  ({})
    property var  slots:    ({})
    property real contentH: 0
    property int  liveCount: 0

    property real panelH: suppressed ? 0 : contentH
    Behavior on panelH {
        SpringAnimation { spring: root.liquid ? 2.7 : 4.2; damping: root.liquid ? 0.21 : 0.4; epsilon: 0.05 }
    }

    height: Math.max(0, panelH)
    clip:   true

    PopupFeed {
        id: feed
        active: root.active
        onLiveChanged: root.relayout()
    }

    function setHeight(uid, h) {
        if (root.heights[uid] === h) return
        root.heights[uid] = h
        root.relayout()
    }

    function finish(uid) {
        delete root.heights[uid]
        feed.finish(uid)
    }

    function relayout() {
        const live = feed.live, s = {}
        const n = Math.min(live.length, root.maxShown)
        let y = root.pad + (n >= 2 ? root.headerH : 0)
        for (let i = 0; i < live.length; i++) {
            const u = live[i]
            if (i >= root.maxShown) { s[u] = { y: y, h: 66, idx: i }; continue }
            const h = root.heights[u] ?? 66
            s[u] = { y: y, h: h, idx: i }
            y += h + root.gap
        }
        root.slots = s
        root.liveCount = live.length
        root.contentH = n ? y - root.gap + root.pad : 0
    }

    // ── HEADER ────────────────────────────────────────────────────────────────
    Item {
        x:       20
        y:       root.pad
        width:   root.width - 40
        height:  30
        opacity: root.liveCount >= 2 ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutQuad } }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.liveCount + " notifications"
                + (root.liveCount > root.maxShown ? " · " + (root.liveCount - root.maxShown) + " more" : "")
            font.family:        Theme.textFont
            font.pixelSize:     11
            font.weight:        700
            font.letterSpacing: 0.6
            font.capitalization: Font.AllUppercase
            color:              Qt.alpha(Theme.fgMain, 0.62)
        }

        Rectangle {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width:  dismissAll.implicitWidth + 20
            height: 24
            radius: 12
            color:  dismissMouse.containsMouse ? Qt.alpha(Theme.accent, 0.14) : "transparent"
            Behavior on color { ColorAnimation { duration: 100 } }

            Text {
                id: dismissAll
                anchors.centerIn: parent
                text:           "Dismiss all"
                font.family:    Theme.textFont
                font.pixelSize: 11
                font.weight:    700
                color:          Theme.accent
            }
            MouseArea {
                id: dismissMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape:  Qt.PointingHandCursor
                onClicked:    Svc.NotificationService.dismissAllPopups()
            }
        }
    }

    // ── ROWS ──────────────────────────────────────────────────────────────────
    Repeater {
        model: feed.cards
        delegate: PanelRow { panel: root }
    }
}
