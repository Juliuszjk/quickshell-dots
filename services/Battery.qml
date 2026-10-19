pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    readonly property int batWarnLow: 20
    readonly property int batWarnCritical: 10
    
    readonly property var batIcons: ({
        charging: "󰂄",
        levels:   ["󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"]
    })

    property alias batCap: batCap
    property alias batStatus: batStatus
    property alias acOnline: acOnline
    property alias batTime: batTime

    function getBatIcon(cap, charging) {
        if (charging) return batIcons.charging;
        if (cap >= 98) return batIcons.levels[9];
        if (cap >= 90) return batIcons.levels[8];
        if (cap >= 80) return batIcons.levels[7];
        if (cap >= 70) return batIcons.levels[6];
        if (cap >= 60) return batIcons.levels[5];
        if (cap >= 50) return batIcons.levels[4];
        if (cap >= 40) return batIcons.levels[3];
        if (cap >= 30) return batIcons.levels[2];
        if (cap >= 20) return batIcons.levels[1];
        return batIcons.levels[0];
    }

    CommandPoll {
        id: powerPoll
        interval: (batStatus.value === "Discharging") ? 3000 : 5000
        command: ["bash", "-lc", `
            info=$(upower -i /org/freedesktop/UPower/devices/battery_BAT0 2>/dev/null)
            cap=$(echo "$info" | grep -E "^\\s*percentage:" | awk '{print $2}' | tr -d '%')
            state=$(echo "$info" | grep -E "^\\s*state:" | awk '{print $2}')
            rate=$(echo "$info" | grep -E "^\\s*energy-rate:" | awk '{print $2}' | tr ',' '.')
            energy=$(echo "$info" | grep -E "^\\s*energy:" | awk '{print $2}' | tr ',' '.')
            full_energy=$(echo "$info" | grep -E "^\\s*energy-full:" | awk '{print $2}' | tr ',' '.')

            rate=\${rate:-0}
            energy=\${energy:-0}
            full_energy=\${full_energy:-0}

            if [[ "$state" == "discharging" ]]; then
                status="Discharging"; ac=0
                time_fmt=$(awk -v r="$rate" -v e="$energy" 'BEGIN {
                    if (r > 0) {
                        mins = int((e / r) * 60);
                        printf "↓ %dh %dm", int(mins/60), mins%60;
                    } else {
                        print "--h --m";
                    }
                }')
            elif [[ "$state" == "charging" ]]; then
                status="Charging"; ac=1
                time_fmt=$(awk -v r="$rate" -v e="$energy" -v fe="$full_energy" 'BEGIN {
                    if (r > 0) {
                        mins = int(((fe - e) / r) * 60);
                        printf "↑ %dh %dm", int(mins/60), mins%60;
                    } else {
                        print "--h --m";
                    }
                }')
            else
                status="Full"; ac=1; time_fmt="Full"
            fi
            echo "$cap|$status|$ac|$time_fmt"
        `]
        parse: function(o) {
            const p = String(o ?? "").trim().split("|")
            return { cap: Number(p[0]) || 0, status: (p[1]||"").trim(), ac: (p[2]||"").trim(), time: (p[3]||"").trim() }
        }
    }

    QtObject {
        id: logic
        property bool f20: false
        property bool f10: false
        function check(cap, status) {
            if (status !== "Discharging") { f20 = false; f10 = false; return; }
            if (cap === 0) return;
            if (cap <= root.batWarnCritical && !f10) {
                Quickshell.execDetached(["bash", "-c", "notify-send -u critical 'Battery Critically Low' 'Please plug in your charger'"])
                f10 = true; f20 = true;
            } else if (cap <= root.batWarnLow && !f20) {
                Quickshell.execDetached(["bash", "-c", "notify-send 'Battery Low' 'Please plug in your charger'"])
                f20 = true;
            }
        }
    }

    QtObject { id: batCap; property int value: powerPoll.value?.cap ?? 0; onValueChanged: logic.check(value, batStatus.value) }
    QtObject { id: batStatus; property string value: powerPoll.value?.status ?? ""; onValueChanged: logic.check(batCap.value, value) }
    QtObject { id: acOnline; property string value: powerPoll.value?.ac ?? "" }
    QtObject { id: batTime; property string value: powerPoll.value?.time ?? "--h --m" }
}
