import QtQuick
import "../../../theme.js" as Theme
import "."

// SideCard — small OSD card next to the main one: mic mute (volume OSD) or the
// night-light mode (brightness OSD).

OsdCard {
    id: root

    required property string activeType
    required property bool micMuted
    required property int nightMode
    required property color sliderColor
    required property var icons

    signal toggleMic()
    signal toggleNight()

    Rectangle {
        anchors { fill: parent; margins: root.sizing.micBtnMargin }
        radius:  Theme.radiusInner
        visible: root.activeType === "volume"
        color:   root.micMuted
                 ? Qt.rgba(Qt.color(Theme.accentRed).r, Qt.color(Theme.accentRed).g, Qt.color(Theme.accentRed).b, root.opacities.micMuteBg)
                 : (micHover.hovered ? Qt.rgba(1, 1, 1, root.opacities.micHoverBg) : "transparent")
        border.width: root.micMuted ? 1 : 0
        border.color: Theme.accentRed
        scale:        micTap.pressed ? root.timingAnim.micScaleDown : 1.0
        Behavior on scale { NumberAnimation { duration: root.timingAnim.micScale; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: root.timingAnim.colorFast } }

        Text {
            anchors.centerIn: parent
            text:           root.micMuted ? root.icons.mic.muted : root.icons.mic.on
            font.family:    Theme.iconFont
            font.pixelSize: root.sizing.micIconSize
            color:          root.micMuted ? Theme.accentRed : root.sliderColor
            Behavior on color { ColorAnimation { duration: root.timingAnim.colorFast } }
        }

        HoverHandler { id: micHover; cursorShape: Qt.PointingHandCursor }
        TapHandler   { id: micTap;   onTapped: root.toggleMic() }
    }

    Rectangle {
        anchors { fill: parent; margins: root.sizing.micBtnMargin }
        radius:  Theme.radiusInner
        visible: root.activeType === "brightness"

        property color accentC: Theme.accentSlider
        color: root.nightMode > 0
               ? (root.nightMode === 1 ? Qt.alpha(accentC, 0.25) : accentC)
               : (nightHover.hovered ? Qt.rgba(1, 1, 1, root.opacities.micHoverBg) : "transparent")
        scale: nightTap.pressed ? root.timingAnim.micScaleDown : 1.0
        Behavior on scale { NumberAnimation { duration: root.timingAnim.micScale; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: root.timingAnim.colorFast } }

        Text {
            anchors.centerIn: parent
            text:           root.icons.night[root.nightMode] ?? root.icons.night[0]
            font.family:    Theme.iconFont
            font.pixelSize: root.sizing.micIconSize
            color:          root.nightMode === 2 ? Theme.fgOnAccent : Theme.accentSlider
        }

        HoverHandler { id: nightHover; cursorShape: Qt.PointingHandCursor }
        TapHandler   { id: nightTap;   onTapped: root.toggleNight() }
    }
}
