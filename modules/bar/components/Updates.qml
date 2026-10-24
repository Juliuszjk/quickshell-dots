import QtQuick
import ".."
import "../../../components/controls"

// Updates
IconTextButton {
    id: root
    required property var barPalette
    required property var logic

    visible:    logic.updateProc.running || (logic.updates.value !== "0" && logic.updates.value !== "")
    icon:       "󰮯"
    text:       logic.updateProc.running ? "…" : logic.updates.value
    bgColor:    barPalette.pillBg
    textColor:  barPalette.accent
    iconColor:  barPalette.accent
    borderWidth: 0; borderColor: "transparent"; hoverColor: barPalette.hoverSpotlight
    onClicked:  logic.updateProc.running = true
}
