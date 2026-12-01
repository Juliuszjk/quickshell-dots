import QtQuick
import QtQuick.Layouts
import "../../../theme.js" as Theme
import "../../../utils"

// TimeBlock — one class or own event on a time axis. Own events are the
// prominent layer (accent fill, bold), classes a quiet one (type tint at 9 %,
// half-strength edge, muted text). `detailed` adds the time column, the full
// meta line and a type chip (Month view's day timeline).

Rectangle {
    id: root

    required property var item
    required property var menu
    property bool detailed: false

    readonly property bool  own:      item.kind === "own"
    readonly property color tint:     menu.colorOf(item)
    readonly property bool  compact:  height < 44
    readonly property bool  selected: menu.selectedKey === item.key

    readonly property color titleColor: own ? Theme.fgOnAccent : Theme.fgMuted
    readonly property color metaColor:  own ? Qt.alpha(Theme.fgOnAccent, 0.8) : Theme.fgMuted
    readonly property string timeText:  Dates.shortTime(item.startTime) + "–" + Dates.shortTime(item.endTime)
    readonly property string metaText: {
        if (own) return detailed ? (item.location || "Google Calendar") : timeText
        const parts = [item.typeLabel]
        if (item.room) parts.push(detailed ? "Room " + item.room : item.room)
        if (detailed && item.lecturer) parts.push(item.lecturer)
        return parts.join(" · ")
    }

    radius:  detailed ? 12 : 10
    color: own ? Theme.accent
               : Qt.alpha(tint, hover.hovered ? 0.15 : 0.09)
    opacity: menu.isPast(item) ? 0.55 : 1
    border.width: selected ? 2 : 0
    border.color: own ? Theme.fgMain : tint
    Behavior on color { ColorAnimation { duration: 120 } }

    // Quiet layer's type edge
    Rectangle {
        x: 0; y: 4
        width:   2
        height:  parent.height - 8
        radius:  1
        visible: !root.own
        color:   Qt.alpha(root.tint, 0.5)
    }

    // ── WEEK BLOCK ────────────────────────────────────────────────────────────
    ColumnLayout {
        visible: !root.detailed && !root.compact
        anchors { fill: parent; leftMargin: 8; rightMargin: 8; topMargin: 5; bottomMargin: 5 }
        spacing: 1

        Text {
            Layout.fillWidth: true
            text:             root.item.title
            wrapMode:         Text.Wrap
            maximumLineCount: 2
            elide:            Text.ElideRight
            lineHeight:       0.95
            font.family:      Theme.textFont
            font.pixelSize:   12
            font.weight:      root.own ? 700 : 500
            color:            root.titleColor
        }
        Text {
            Layout.fillWidth: true
            text:           root.metaText
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 11
            color:          root.metaColor
            opacity:        root.own ? 1 : 0.8
        }
        Item { Layout.fillHeight: true }
    }

    // ── ONE-LINE BLOCK (short slots) ──────────────────────────────────────────
    RowLayout {
        visible: !root.detailed && root.compact
        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
        spacing: 6

        Text {
            Layout.fillWidth: true
            text:           root.item.title
            elide:          Text.ElideRight
            font.family:    Theme.textFont
            font.pixelSize: 12
            font.weight:    root.own ? 700 : 500
            color:          root.titleColor
        }
        Text {
            text:           root.metaText
            font.family:    Theme.textFont
            font.pixelSize: 11
            color:          root.metaColor
            opacity:        root.own ? 1 : 0.8
        }
    }

    // ── DETAILED BLOCK ────────────────────────────────────────────────────────
    RowLayout {
        visible: root.detailed
        anchors { fill: parent; leftMargin: 12; rightMargin: 10; topMargin: root.compact ? 0 : 6; bottomMargin: root.compact ? 0 : 6 }
        spacing: 12

        Text {
            Layout.preferredWidth: 84
            Layout.alignment:      root.compact ? Qt.AlignVCenter : Qt.AlignTop
            text:           root.timeText
            font.family:    Theme.textFont
            font.pixelSize: 12
            font.weight:    600
            font.features:  { "tnum": 1 }
            color:          root.metaColor
        }
        ColumnLayout {
            Layout.fillWidth:  true
            Layout.alignment:  root.compact ? Qt.AlignVCenter : Qt.AlignTop
            spacing: 1

            Text {
                Layout.fillWidth: true
                text:           root.item.title
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 13
                font.weight:    root.own ? 700 : 500
                color:          root.titleColor
            }
            Text {
                Layout.fillWidth: true
                visible:        !root.compact
                text:           root.metaText
                elide:          Text.ElideRight
                font.family:    Theme.textFont
                font.pixelSize: 12
                color:          root.metaColor
            }
        }
        TypeChip {
            Layout.alignment: root.compact ? Qt.AlignVCenter : Qt.AlignTop
            visible: !root.own
            label:   root.item.typeLabel
            tint:    root.tint
        }
    }

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler   { onTapped: root.menu.openItem(root.item) }
}
