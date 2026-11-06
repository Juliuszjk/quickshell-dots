import QtQuick
import QtQuick.Effects
import Qt5Compat.GraphicalEffects
import "../../../theme.js" as Theme

// ApplyFx — the apply animation: the selected card lifts a little and settles,
// then the blurred backdrop comes into focus, starting at the card and spreading
// outward, until the sharp wallpaper fills the screen. The picture never moves
// or scales. covered() fires then, so the owner can set it underneath without a
// visible change.

Item {
    id: root

    property PickerPalette pc
    property Item          backdrop             // the blurred start, as drawn now

    property rect   from                        // the selected card, in this item's coordinates
    property string thumb: ""
    property string path:  ""                   // full-size picture, sharp once it fills the screen
    property real   lift:  0                    // 0 at rest → 1 lifted
    property real   ring:  1                    // the card's outline
    property real   card:  1                    // the card's own picture
    property real   grow:  0                    // 0 nothing in focus → 1 the whole screen

    readonly property real feather: 620
    // Farthest screen corner from the card: the sharp edge must pass it
    readonly property real reach: Math.hypot(Math.max(from.x, width - from.x - from.width),
                                             Math.max(from.y, height - from.y - from.height))

    signal covered()

    // covered() waits for the full-size picture too (or its failure), so the
    // handover to awww never shows a sharper frame
    property bool _played: false
    function finish() {
        if (_played && full.status !== Image.Loading) {
            _played = false
            covered()
        }
    }

    visible: false

    function start(rect, thumbPath, fullPath) {
        from    = rect
        thumb   = thumbPath
        path    = fullPath
        visible = true
        anim.start()
    }

    // Swallows clicks: the picker must not close or move under the animation
    MouseArea { anchors.fill: parent }

    // ── FOCUS LEVELS ──────────────────────────────────────────────────────────
    Item {
        id: sharpPic
        anchors.fill: parent
        visible:      false

        Image {
            anchors.fill: parent
            source:       root.thumb ? "file://" + root.thumb : ""
            fillMode:     Image.PreserveAspectCrop
        }
        Image {
            id: full
            anchors.fill: parent
            source:       root.path ? "file://" + root.path : ""
            sourceSize:   Qt.size(root.width, root.height)
            fillMode:     Image.PreserveAspectCrop
            asynchronous: true
            opacity:      status === Image.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 150 } }
            onStatusChanged: root.finish()
        }
    }

    // A lighter blur between the backdrop and the sharp picture; drawn small and
    // scaled up like the backdrop
    Item {
        id: midLayer
        anchors.fill: parent
        visible:      false
        clip:         true

        Item {
            id: midPic
            width:   640
            height:  Math.round(640 * root.height / Math.max(1, root.width))
            visible: false
            Image {
                anchors.fill: parent
                source:       root.thumb ? "file://" + root.thumb : ""
                sourceSize:   Qt.size(midPic.width, midPic.height)
                fillMode:     Image.PreserveAspectCrop
            }
        }
        MultiEffect {
            source:             midPic
            width:              midPic.width
            height:             midPic.height
            anchors.centerIn:   parent
            scale:              root.width / midPic.width * 1.04
            autoPaddingEnabled: false
            blurEnabled:        true
            blur:               1
            blurMax:            12
        }
        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.25) }
    }

    ShaderEffect {
        anchors.fill: parent
        visible:      root.grow > 0

        property var  sharp:   ShaderEffectSource { sourceItem: sharpPic; hideSource: true }
        property var  mid:     ShaderEffectSource { sourceItem: midLayer; hideSource: true }
        property var  blurred: ShaderEffectSource { sourceItem: root.backdrop }
        property size size:    Qt.size(width, height)
        property rect rect:    root.from
        property real radius:  Theme.radiusOuter
        // From the card (edge 0) until the band has passed the farthest corner
        property real edge:    root.grow * (root.reach + root.feather)
        property real feather: root.feather
        fragmentShader: Qt.resolvedUrl("../shaders/reveal.frag.qsb")
    }

    // ── CARD ──────────────────────────────────────────────────────────────────
    Item {
        id: shape
        x:      root.from.x
        y:      root.from.y
        width:  root.from.width
        height: root.from.height
        scale:  1 + 0.06 * root.lift
        transform: Translate { y: -16 * root.lift }

        // Same outline as the selected card
        Rectangle {
            readonly property int off: 6
            anchors { fill: parent; margins: -(off + border.width) }
            radius:       Theme.radiusOuter + off + border.width
            color:        "transparent"
            border.width: 4
            border.color: root.pc.accent
            opacity:      root.ring
        }

        Rectangle { id: mask; anchors.fill: parent; radius: Theme.radiusOuter; visible: false }

        Image {
            anchors.fill:  parent
            source:        root.thumb ? "file://" + root.thumb : ""
            sourceSize:    Qt.size(width, height)
            fillMode:      Image.PreserveAspectCrop
            opacity:       root.card
            layer.enabled: true
            layer.effect:  OpacityMask { maskSource: mask }
        }
    }

    SequentialAnimation {
        id: anim
        ParallelAnimation {
            SequentialAnimation {
                NumberAnimation { target: root; property: "lift"; to: 1; duration: 270; easing.type: Easing.OutCubic }
                NumberAnimation { target: root; property: "lift"; to: 0; duration: 260; easing.type: Easing.InOutQuad }
            }
            SequentialAnimation {
                PauseAnimation  { duration: 500 }
                NumberAnimation { target: root; property: "ring"; to: 0; duration: 150; easing.type: Easing.OutQuad }
            }
            SequentialAnimation {
                PauseAnimation  { duration: 530 }
                NumberAnimation { target: root; property: "card"; to: 0; duration: 380; easing.type: Easing.OutQuad }
            }
            SequentialAnimation {
                PauseAnimation  { duration: 530 }
                NumberAnimation { target: root; property: "grow"; to: 1; duration: 1400; easing.type: Easing.OutCubic }
            }
        }
        ScriptAction { script: { root._played = true; root.finish() } }
    }
}
