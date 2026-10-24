import QtQuick

// OsdConfig — OSD tunables: timings, limits, sizes, icon sets and the volume /
// brightness icon pickers.

QtObject {
    id: root

    readonly property var timing: ({
        osdHide:    2600,
        windowHide: 500
    })

    readonly property var limits: ({
        volMax: 150,
        briMin: 1,
        briMax: 100
    })

    readonly property var sizing: ({
        windowW:      460,
        windowH:      110,
        toastRoom:    64,     // above the pill for a toast while the OSD is up
        bottomMargin: 40,
        pillH:        56,
        padH:         8,
        gap:          12,
        badge:        40,     // icon badge and side button
        iconSize:     20,
        trackW:       200,
        trackH:       6,
        trackHActive: 10,
        thumb:        16,
        thumbActive:  18,
        thumbDot:     6,
        valueW:       40
    })

    readonly property var icons: ({
        vol:     [{ threshold: 70, icon: "󰕾" }, { threshold: 35, icon: "󰖀" }, { threshold: 0, icon: "󰕿" }],
        volMute: "󰝟",
        bri:     [{ threshold: 75, icon: "󰃠" }, { threshold: 40, icon: "󰃟" }, { threshold: 10, icon: "󰃞" }, { threshold: 0, icon: "󰃝" }],
        mic:     { on: "󰍬", muted: "󰍭" },
        hp:      "",
        night:   ["󰖨", "󰆉", "󰖔"]
    })

    function volumeIcon(vol, muted) {
        if (muted || vol === 0)
            return icons.volMute
        return icons.vol.find(i => vol >= i.threshold)?.icon ?? "󰕿"
    }

    function brightnessIcon(p) {
        return icons.bri.find(i => p >= i.threshold)?.icon ?? "󰃝"
    }
}
