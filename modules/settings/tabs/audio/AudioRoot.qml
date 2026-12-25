import QtQuick
import "../../../../utils"

// AudioRoot — shared state for the audio tab: Bluetooth profile switching and
// icon lookup. Devices, streams and volumes come from the Audio service (Pipewire).

Item {
    id: ctx

    readonly property string fallbackAppIcon: "󰎆"
    readonly property var sinkIcons: [
        { keys: ["head", "ear", "bud", "bluez"], icon: "󰋋" },
        { keys: ["hdmi", "dp"], icon: "󰍹" }
    ]
    readonly property string fallbackSinkIcon: "󰓃"
    readonly property string fallbackSourceIcon: "󰍬"

    function getAppIcon(name) {
        return Icons.forApp(name, ctx.fallbackAppIcon, true)
    }

    function getSinkIcon(name, isOutput) {
        if (!isOutput) return ctx.fallbackSourceIcon
        const n = String(name || "").toLowerCase()
        for (let i = 0; i < ctx.sinkIcons.length; i++) {
            if (ctx.sinkIcons[i].keys.some(function(k) { return n.includes(k) })) return ctx.sinkIcons[i].icon
        }
        return ctx.fallbackSinkIcon
    }
}
