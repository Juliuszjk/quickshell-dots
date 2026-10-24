import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../services" as Svc

// FrameZones — invisible strips on every edge that reserve the "frame" bar
// style's border and the bar (exclusive zones), so windows never sit under them.
// The Bar's own surface draws the frame and ignores these zones, otherwise the
// side strips would push it in from the screen edges.

Scope {
    id: root

    property bool active:  false
    readonly property int frameW: Svc.BarStyle.frameW
    readonly property int barH:   Svc.BarStyle.barH

    Variants {
        model: root.active ? ["top", "left", "right", "bottom"] : []

        PanelWindow {
            required property string modelData

            anchors {
                left:   modelData !== "right"
                right:  modelData !== "left"
                top:    modelData !== "bottom"
                bottom: modelData !== "top"
            }
            implicitWidth:  1
            implicitHeight: 1
            color: "transparent"
            mask:  Region {}

            WlrLayershell.layer:         WlrLayer.Bottom
            WlrLayershell.exclusiveZone: modelData === "top" ? root.barH : root.frameW
            WlrLayershell.namespace:     "shell-frame"
        }
    }
}
