import QtQuick
import ".."
import "../../../components/controls"

// Updates — the bar pill with the pending update count; hidden at zero, a click
// runs the update (Svc.Updates.startUpdate).
IconTextButton {
    id: root
    required property var barPalette
    required property var logic

    visible:    logic.running || (logic.count !== "0" && logic.count !== "")
    icon:       "󰮯"
    text:       logic.running ? "…" : logic.count
    bgColor:    barPalette.pillBg
    textColor:  barPalette.accent
    iconColor:  barPalette.accent
    borderWidth: 0; borderColor: "transparent"; hoverColor: barPalette.hoverSpotlight
    onClicked:  logic.startUpdate()
}
