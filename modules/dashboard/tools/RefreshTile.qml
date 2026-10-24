import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../../../theme.js" as Theme
import "../shared"

// RefreshTile — the focused monitor's refresh rate, one chip per rate it offers
// at its current resolution; picking one applies it live and persists it like
// Settings → Display (scripts/set-monitor-mode).

Tile {
    id: root

    property string monitor: ""
    property string res:     ""
    property int    hz:      0
    property var    rates:   []

    implicitHeight: 60

    function load() { query.running = true }
    Component.onCompleted: load()

    Process {
        id: query
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let mons = []
                try { mons = JSON.parse(text) } catch (e) { return }
                const m = mons.find(x => x.focused) ?? mons[0]
                if (!m) return
                root.monitor = m.name
                root.res = m.width + "x" + m.height
                root.hz = Math.round(m.refreshRate)
                root.rates = [...new Set(m.availableModes
                    .filter(s => s.startsWith(root.res + "@"))
                    .map(s => Math.round(parseFloat(s.split("@")[1]))))].sort((a, b) => a - b)
            }
        }
    }

    function apply(hz) {
        const mode = root.res + "@" + hz
        Quickshell.execDetached(["hyprctl", "eval",
            "hl.monitor({ output = '" + root.monitor + "', mode = '" + mode + "', position = 'auto', scale = '1' })"])
        Quickshell.execDetached([Quickshell.shellDir + "/scripts/set-monitor-mode", root.monitor, mode])
        root.hz = hz
        reload.restart()
    }
    Timer { id: reload; interval: 1500; onTriggered: root.load() }

    RowLayout {
        anchors { fill: parent; leftMargin: 14; rightMargin: 12 }
        spacing: 10

        Text { text: "󰍹"; font.family: Theme.iconFont; font.pixelSize: 19; color: Theme.accent }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text { text: "Refresh rate"; font.family: Theme.textFont; font.pixelSize: 13; font.weight: 800; color: Theme.fgMain }
            Text {
                text: root.rates.length > 1 && root.hz === root.rates[0] ? "Saves battery" : "Smoothest"
                font.family: Theme.textFont; font.pixelSize: 11; color: Theme.fgMuted
            }
        }
        Row {
            spacing: 4
            Repeater {
                model: root.rates
                delegate: Chip {
                    required property int modelData
                    text: modelData + " Hz"
                    on:   root.hz === modelData
                    onClicked: if (!on) root.apply(modelData)
                }
            }
        }
    }
}
