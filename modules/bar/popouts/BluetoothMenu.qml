import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import ".."
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../../../components/controls"
import "../../../components/widgets"

// BluetoothMenu — bar dropdown: Bluetooth power, connected and paired devices with
// battery levels, quick connect / disconnect, link to Settings.

BarDropdownMenu {
    id: root

    required property var barPalette

    signal requestSettingsOpen()
    menuBgColor: barPalette.bg

    readonly property var adapter: Svc.BluetoothService.adapter
    readonly property bool btEnabled: Svc.BluetoothService.enabled
    readonly property var deviceList: Svc.BluetoothService.devices
    readonly property int connectedCount: Svc.BluetoothService.connected.length

    // ── HEADER ────────────────────────────────────────────────────────────────
    Text {
        text: qsTr("Bluetooth")
        color: Theme.fgMain
        font.family: Theme.textFont
        font.pixelSize: 15
        font.bold: true
        Layout.fillWidth: true
        Layout.topMargin: 2
        Layout.leftMargin: 2
    }

    // ── ENABLED TOGGLE ────────────────────────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 30
        spacing: 6

        Text {
            text: qsTr("Enabled")
            color: Theme.fgMain
            font.family: Theme.textFont
            font.pixelSize: 13
            Layout.fillWidth: true
            Layout.leftMargin: 2
        }

        Toggle {
            compact: true
            checked: root.btEnabled
            onToggled: Svc.BluetoothService.toggle()
        }
    }

    // ── DISCOVERING TOGGLE ────────────────────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 30
        spacing: 6

        Text {
            text: qsTr("Discovering")
            color: root.btEnabled ? Theme.fgMain : Theme.fgMuted
            font.family: Theme.textFont
            font.pixelSize: 13
            Layout.fillWidth: true
            Layout.leftMargin: 2
        }

        Toggle {
            compact: true
            enabled: root.btEnabled
            checked: root.adapter?.discovering ?? false
            onToggled: Svc.BluetoothService.toggleDiscovery()
        }
    }

    Text {
        visible: root.btEnabled
        text: root.connectedCount > 0
            ? qsTr("%1 devices available (%2 connected)").arg(root.deviceList.length).arg(root.connectedCount)
            : qsTr("%1 devices available").arg(root.deviceList.length)
        color: Theme.fgMuted
        font.family: Theme.textFont
        font.pixelSize: 12
        Layout.fillWidth: true
        Layout.leftMargin: 2
        Layout.topMargin: 2
    }

    Separator {
        Layout.topMargin: 4
    }

    // ── SAVED DEVICES ─────────────────────────────────────────────────────────
    Repeater {
        model: ScriptModel {
            values: {
                if (!root.btEnabled) return [];
                return root.deviceList
                    .filter(d => d.paired || d.bonded)
                    .sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name));
            }
        }
        delegate: BluetoothMenuItem { menu: root }
    }

    // ── DYNAMIC SEPARATOR ─────────────────────────────────────────────────────
    Separator {
        Layout.topMargin: 4
        Layout.bottomMargin: 4
        // Show only if both saved and unsaved devices exist simultaneously
        visible: {
            if (!root.btEnabled) return false;
            const devs = root.deviceList;
            const hasPaired = devs.some(d => d.paired || d.bonded);
            const hasUnpaired = devs.some(d => !(d.paired || d.bonded));
            return hasPaired && hasUnpaired;
        }
    }

    // ── AVAILABLE DEVICES ─────────────────────────────────────────────────────
    Repeater {
        model: ScriptModel {
            values: {
                if (!root.btEnabled) return [];
                return root.deviceList
                    .filter(d => !(d.paired || d.bonded))
                    .sort((a, b) => a.name.localeCompare(b.name))
                    .slice(0, 8);
            }
        }
        delegate: BluetoothMenuItem { menu: root }
    }

    Separator {
        Layout.topMargin: 4
    }

    // ── OPEN SETTINGS (Bluetooth tab = index 2) ───────────────────────────────
    PillButton {
        icon:  "󰒓"
        label: qsTr("Open settings")
        onClicked: {
            root.cancelClose()
            root.requestSettingsOpen()
        }
    }
}
