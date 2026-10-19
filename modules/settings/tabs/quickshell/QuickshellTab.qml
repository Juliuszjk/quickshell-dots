import QtQuick
import QtQuick.Layouts

// QuickshellTab — Settings → Quickshell: profile and colour scheme.

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    Flickable {
        id: flick
        anchors.fill: parent
        anchors.margins: 20
        clip: true

        readonly property bool canScroll: contentCol.implicitHeight > flick.height

        contentWidth: width
        contentHeight: Math.max(height, contentCol.implicitHeight)
        interactive: canScroll
        boundsBehavior: Flickable.StopAtBounds

        onCanScrollChanged: {
            if (!canScroll) contentY = 0
        }

        Behavior on contentY {
            enabled: !flick.dragging && !flick.flicking
            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
        }

        WheelHandler {
            enabled: flick.canScroll
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: function(event) {
                const maxScroll = Math.max(0, flick.contentHeight - flick.height)
                flick.contentY = Math.max(0, Math.min(maxScroll, flick.contentY - event.angleDelta.y * 0.6))
                event.accepted = true
            }
        }

        ColumnLayout {
            id: contentCol
            width: flick.width
            // Center vertically when everything fits; anchor to top when scrolling is active
            y: flick.canScroll ? 0 : Math.round((flick.height - implicitHeight) / 2)
            spacing: flick.height < 650 ? 24 : 48

            ProfileModule {
                Layout.alignment: Qt.AlignHCenter
            }

            ColorPickerModule {
                Layout.alignment: Qt.AlignHCenter
            }
        }
    }
}
