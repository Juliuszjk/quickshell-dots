import QtQuick

// AnimatedContainer — slides and fades the OSD cards in and out with osdVisible.

Item {
    id: root

    required property bool osdVisible
    required property var timingAnim

    default property alias content: contentSlot.data

    implicitWidth:  contentSlot.childrenRect.width
    implicitHeight: contentSlot.childrenRect.height

    opacity: root.osdVisible ? 1.0 : 0.0
    Behavior on opacity {
        NumberAnimation {
            duration:    root.osdVisible ? root.timingAnim.showOpacity : root.timingAnim.hideOpacity
            easing.type: root.osdVisible ? Easing.OutQuad : Easing.InCubic
        }
    }

    transform: Translate {
        y: root.osdVisible ? 0 : root.timingAnim.translateY
        Behavior on y {
            NumberAnimation {
                duration:    root.osdVisible ? root.timingAnim.showTranslate : root.timingAnim.hideTranslate
                easing.type: root.osdVisible ? Easing.OutCubic : Easing.InCubic
            }
        }
    }

    Item {
        id: contentSlot
    }
}
