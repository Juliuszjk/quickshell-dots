pragma Singleton
import QtQuick
import Quickshell

// Hardware — device names for this machine, in one place. Change them here when
// the shell runs on other hardware (see /sys/class/{backlight,net,power_supply,hwmon}).

Singleton {
    readonly property string backlight: "intel_backlight"   // brightnessctl -d (also in scripts/brightness)
    readonly property string wifiIface: "wlan0"             // nmcli ifname, iw dev
    readonly property string battery:   "BAT0"              // UPower nativePath, sysfs
    readonly property string cpuHwmon:  "coretemp"          // /sys/class/hwmon/*/name
    readonly property string gpuPci:    "0000:01:00.0"      // NVIDIA dGPU, /sys/bus/pci/devices
}
