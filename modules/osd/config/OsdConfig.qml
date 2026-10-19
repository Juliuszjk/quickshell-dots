import QtQuick
import Quickshell

QtObject {
    id: root

    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/quickshell"

    readonly property var paths: ({
        mic:   cacheDir + "/mic",
        vol:   cacheDir + "/volume",
        bri:   cacheDir + "/brightness",
        night: "/tmp/night_mode_state"
    })

    readonly property var cmds: ({
        micToggle: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"],
        volMute:   ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@",   "toggle"],
        volSet: function(v) { return ["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (v / 100).toFixed(2), "--limit", "1.5"] },
        briSet:      function(p) { return ["bash", "-c", "brightnessctl -d intel_backlight set " + p + "% && echo " + p + " > " + root.paths.bri + " &"] },
        nightToggle: ["bash", "-c", "cycle-night"],
        sinkPoll: ["bash", "-c", "wpctl inspect @DEFAULT_AUDIO_SINK@ 2>/dev/null"]
    })

    readonly property var timing: ({
        osdHide:    2600,
        windowHide: 350,
        throttle:   40,
        sinkPoll:   6000
    })

    readonly property var limits: ({
        volMax: 150,
        briMin: 1,
        briMax: 100
    })

    readonly property var sizing: ({
        windowW:          460,
        windowH:          160,
        bottomMargin:     40,
        rowSpacing:       16,
        mainCardW:        300,
        mainCardH:        110,
        sideCardW:        110,
        sideCardH:        110,
        shadowInset:      2,
        shadowBorder:     8,
        cardMarginH:      20,
        cardSpacing:      14,
        iconColW:         48,
        iconColH:         60,
        iconWrapperSize:  34,
        iconSize:         28,
        hpImgSize:        30,
        volLabelSize:     11,
        trackLabelSize:   13,
        sliderContainerH: 20,
        sliderTrackNorm:  8,
        sliderTrackDrag:  10,
        sliderThumbNorm:  14,
        sliderThumbDrag:  18,
        sliderThumbDot:   7,
        sliderThumbDotR:  3.5,
        briLabelSize:     13,
        briIconBaseSize:  28,
        briIconBoost:     6,
        icColSpacing1:    3,
        icColSpacing2:    2,
        sliderSpacing:    10,
        micBtnMargin:     16,
        micIconSize:      28,
        glowInset:        1
    })

    readonly property var timingAnim: ({
        showOpacity:    80,
        hideOpacity:    250,
        showTranslate:  120,
        hideTranslate:  250,
        translateY:     22,
        iconPulse1:     80,
        iconPulse2:     180,
        iconPulseScale: 1.22,
        briPulseScale:  1.18,
        colorFast:      150,
        colorMid:       200,
        colorSlow:      400,
        trackH:         120,
        trackW:         120,
        thumbSize:      120,
        glowColor:      150,
        micScale:       150,
        micScaleDown:   0.92
    })

    readonly property var opacities: ({
        shadow:       0.6,
        shadowAlpha:  0.28,
        cardBg:       0.80,
        sliderTrack:  0.80,
        volGlowMax:   0.05,
        briGlowMax:   0.06,
        labelText:    0.7,
        valueText:    0.85,
        micMuteBg:    0.15,
        micHoverBg:   0.06,
        thumbDot:     0.75
    })

    readonly property var icons: ({
        vol:     [{ threshold: 70, icon: "󰕾" }, { threshold: 35, icon: "󰖀" }, { threshold: 0, icon: "󰕿" }],
        volMute: "󰝟",
        bri:     [{ threshold: 75, icon: "󰃠" }, { threshold: 40, icon: "󰃟" }, { threshold: 10, icon: "󰃞" }, { threshold: 0, icon: "󰃝" }],
        mic:     { on: "󰍬", muted: "󰍭" },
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
