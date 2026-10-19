pragma Singleton
import QtQuick
import Quickshell

// Hardware — device names for this machine, in one place. Change them here when
// the shell runs on other hardware (see /sys/class/{backlight,net,power_supply}).

Singleton {
    readonly property string backlight: "intel_backlight"   // brightnessctl -d
    readonly property string wifiIface: "wlan0"             // nmcli ifname, iw dev
    readonly property string battery:   "BAT0"              // UPower nativePath, sysfs
}
