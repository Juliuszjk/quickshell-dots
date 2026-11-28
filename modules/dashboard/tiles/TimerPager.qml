import QtQuick
import "../../../services" as Svc
import "../../../theme.js" as Theme

// TimerPager — the clock tile's lower half while timers or the stopwatch run:
// one page each (ring or dial, digits, name, compact controls), switched by
// dragging, the wheel or the dots below. Pages are keyed by timer id, so the
// shown page survives Svc.Timers replacing its array. Digits follow the
// service's 1 Hz tick only while `active` (the Dashboard is open).

Item {
    id: root

    property bool active: true

    // Wall ms the pages read; frozen while the Dashboard is closed
    property real now: 0
    Binding on now { when: root.active; value: Svc.Timers.now; restoreMode: Binding.RestoreNone }

    // "t<id>" per timer by id (the service's order moves on pause or +1 min),
    // then "sw"; a string, so the model resets only when the set of pages changes
    readonly property string keyStr: Svc.Timers.timers.map(t => t.id).sort((a, b) => a - b).map(id => "t" + id)
                                     .concat(Svc.Timers.stopwatch.active ? ["sw"] : []).join(",")
    property string curKey: ""

    function _sync() {
        const keys = keyStr === "" ? [] : keyStr.split(",")
        const keep = curKey, old = list.currentIndex
        list.model = keys
        let i = keys.indexOf(keep)
        if (i < 0) i = Math.max(0, Math.min(old, keys.length - 1))
        list.currentIndex = i
        list.positionViewAtIndex(i, ListView.Beginning)
        if (keys.length) curKey = keys[i]
    }
    onKeyStrChanged:       _sync()
    Component.onCompleted: _sync()

    // ── PAGES ─────────────────────────────────────────────────────────────────
    ListView {
        id: list
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: dots.top; bottomMargin: dots.visible ? Theme.gapCard : 0 }
        orientation:           ListView.Horizontal
        clip:                  true
        snapMode:              ListView.SnapOneItem
        highlightRangeMode:    ListView.StrictlyEnforceRange
        highlightMoveDuration: 250
        boundsBehavior:        Flickable.StopAtBounds
        onCurrentIndexChanged: if (currentIndex >= 0 && model && currentIndex < model.length) root.curKey = model[currentIndex]

        delegate: Item {
            id: page
            required property string modelData
            readonly property bool isSw: modelData === "sw"
            readonly property var  t: {
                Svc.Timers.timers   // re-read when the service replaces the object
                return isSw ? null : Svc.Timers.get(Number(modelData.slice(1)))
            }
            width:  list.width
            height: list.height
            // Off-view pages hidden outright: clip alone let a Shape show through
            visible: x + width > list.contentX && x < list.contentX + list.width

            TimerPage {
                anchors.fill: parent
                isSw:  page.isSw
                timer: page.t
                now:   root.now
            }
        }
    }

    // Wheel or touchpad: one page per notch, left/right or up/down
    WheelHandler {
        target: null
        property real acc: 0
        onWheel: ev => {
            const d = Math.abs(ev.angleDelta.x) > Math.abs(ev.angleDelta.y) ? ev.angleDelta.x : ev.angleDelta.y
            acc += d
            if (Math.abs(acc) < 120) return
            if (acc < 0) list.incrementCurrentIndex()
            else         list.decrementCurrentIndex()
            acc = 0
        }
    }

    Row {
        id: dots
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        spacing: 5
        height:  list.count > 1 ? 6 : 0
        visible: list.count > 1
        Repeater {
            model: list.count
            delegate: Rectangle {
                required property int index
                readonly property bool cur: index === list.currentIndex
                width: cur ? 12 : 6; height: 6; radius: 3
                color: cur ? Theme.accent : Qt.alpha(Theme.fgMuted, 0.35)
                Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                MouseArea { anchors.fill: parent; anchors.margins: -3; onClicked: list.currentIndex = parent.index }
            }
        }
    }
}
