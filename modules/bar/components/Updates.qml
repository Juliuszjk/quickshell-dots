import QtQuick
import ".."
import "../../../components/controls"
import "../../../components/widgets"
import "../../../services" as Svc
import "../../../utils"
import "../../../theme.js" as Theme

// Updates — the bar pill with the number of pending updates (repositories, AUR
// and Flatpak together); hidden at zero. A click opens UpdatesMenu, which lists
// them and runs the update. While an update runs, a ring around the glyph fills
// and the number counts down what is left; afterwards a red glyph stays for a
// failed run, or for one that installed packages wanting a restart.
Item {
    id: root

    property Item overlay: null   // Bar's menu layer, where the dropdown is drawn
    property bool menuOpen: false

    readonly property bool running: Svc.Updates.running
    readonly property bool failed:  Svc.Updates.phase === "error"
    readonly property bool restart: Svc.Updates.restartNeeded && !Svc.Updates.busy

    visible: Svc.Updates.total > 0 || Svc.Updates.busy || Svc.Updates.inTerminal
             || Svc.Updates.active || Svc.Updates.restartNeeded
    width:   pillButton.implicitWidth
    height:  pillButton.height

    UpdatesMenu {
        id: menu
        overlay:     root.overlay
        anchorItem:  pillButton
        triggerItem: root.menuOpen ? pillButton : null
        onRequestClose: root.menuOpen = false
    }

    // The ring turns while pacman downloads (nothing counts yet)
    property real spin: 0
    readonly property bool ticking: Svc.Updates.phase === "download"
    onTickingChanged: ticking ? Motion.acquire() : Motion.release()
    Component.onDestruction: if (ticking) Motion.release()
    Connections {
        target:  Motion
        enabled: root.ticking
        function onTick(dt) { root.spin = (root.spin + dt * 430) % 360 }
    }

    ButtonBase {
        id: pillButton
        height:        34
        implicitWidth: row.implicitWidth + 24
        // While the dropdown is shown it draws this background as part of its shape
        bgColor:     menu.isVisible ? "transparent" : Svc.BarStyle.pillBg
        borderWidth: 0; borderColor: "transparent"; hoverColor: Theme.hoverSpotlight
        onClicked:   root.menuOpen = !root.menuOpen

        HoverHandler {
            onHoveredChanged: hovered ? menu.cancelClose() : (root.menuOpen && menu.scheduleClose())
        }

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 8

            Item {
                anchors.verticalCenter: parent.verticalCenter
                width:  root.running ? 25 : glyph.implicitWidth
                height: 25

                CircularProgress {
                    anchors.fill: parent
                    visible:   root.running
                    value:     Svc.Updates.phase === "download" ? 0.22
                             : Svc.Updates.runTotal > 0 ? Svc.Updates.runDone / Svc.Updates.runTotal : 0
                    rotation:  Svc.Updates.phase === "download" ? root.spin : 0
                    thickness: 2.5
                    gapAngle:  0
                    bgColour:  Theme.bgItem
                }
                Text {
                    id: glyph
                    anchors.centerIn: parent
                    text:           root.failed ? "󰀨" : root.restart ? "󰜉" : "󰮯"
                    color:          root.failed || root.restart ? Theme.accentRed : Theme.accent
                    font.family:    Theme.iconFont
                    font.pixelSize: root.running ? 11 : 16
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: text !== ""
                text: Svc.Updates.inTerminal ? "…"
                    : root.running ? String(Svc.Updates.runTotal - Svc.Updates.runDone)
                    : root.failed  ? ""
                    : root.restart && Svc.Updates.total === 0 ? ""
                    : String(Svc.Updates.total)
                color:          Theme.accent
                font.family:    Theme.textFont
                font.pixelSize: 15
                font.weight:    700
                font.features:  { "tnum": 1 }
            }
        }
    }
}
