import QtQuick
import ".."
import "../../../components/controls"
import "../../../services" as Svc
import "../../../theme.js" as Theme

// Updates — the bar pill with the pending update count; hidden at zero, a click
// runs the update (Svc.Updates.startUpdate).
IconTextButton {
    id: root
    visible:    Svc.Updates.running || (Svc.Updates.count !== "0" && Svc.Updates.count !== "")
    icon:       "󰮯"
    text:       Svc.Updates.running ? "…" : Svc.Updates.count
    bgColor:    Svc.BarStyle.pillBg
    textColor:  Theme.accent
    iconColor:  Theme.accent
    borderWidth: 0; borderColor: "transparent"; hoverColor: Theme.hoverSpotlight
    onClicked:  Svc.Updates.startUpdate()
}
