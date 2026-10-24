import QtQuick
import QtQuick.Layouts
import "../../../../components/popouts"
import "../../../../components/widgets"

// InputTab — Display → Input Devices: mouse acceleration and sensitivity,
// touchpad scroll, key repeat, input flags.

ColumnLayout {
    required property var ctx

    spacing: 8

    SectionHeader { variant: "label"; text: "Mouse Acceleration" }
    PillSelector {
        Layout.fillWidth: true
        model: ctx.accelMap
        currentValue: ctx.accelMode
        onSelected: function(v) { ctx.setAccel(v) }
    }

    ValueSlider {
        label: "Mouse Sensitivity"
        icon: "󰍽"
        valMin: -100; valMax: 100; valStep: 5
        currentVal: Math.round(ctx.sensitivity * 100)
        unit: ""
        displayOverride: (ctx.sensitivity >= 0 ? "+" : "") + ctx.sensitivity.toFixed(2)
        onMoved: function(v) {
            ctx.sensitivity = v / 100
            ctx.hyprSetLive("input:sensitivity", (v / 100).toFixed(2), ctx.hyprLua)
        }
        Layout.fillWidth: true
    }

    ValueSlider {
        label: "Touchpad Scroll"
        icon: "󱕱"
        valMin: 10; valMax: 200; valStep: 10
        currentVal: Math.round(ctx.scrollFactor * 100)
        unit: ""
        displayOverride: ctx.scrollFactor.toFixed(1) + "×"
        onMoved: function(v) {
            ctx.scrollFactor = v / 100
            ctx.hyprSetLive("input:touchpad:scroll_factor", (v / 100).toFixed(1), ctx.hyprLua)
        }
        Layout.fillWidth: true
    }

    ValueSlider {
        label: "Key Repeat Rate"
        icon: "󰌌"
        valMin: 10; valMax: 100; valStep: 5
        currentVal: ctx.repeatRate
        unit: "/s"
        onMoved: function(v) {
            ctx.repeatRate = v
            ctx.hyprSetLive("input:repeat_rate", v, ctx.hyprLua)
        }
        Layout.fillWidth: true
    }

    ValueSlider {
        label: "Key Repeat Delay"
        icon: "󰔛"
        valMin: 100; valMax: 1000; valStep: 50
        currentVal: ctx.repeatDelay
        unit: "ms"
        onMoved: function(v) {
            ctx.repeatDelay = v
            ctx.hyprSetLive("input:repeat_delay", v, ctx.hyprLua)
        }
        Layout.fillWidth: true
    }

    Repeater {
        model: ctx.inputFlagsMap

        delegate: FlagRow {
            ctx: parent.ctx
            propName: modelData.prop
            hyprPath: modelData.p
            confFile: ctx.confFileFor("i")
            liveApply: modelData.live
            icon: modelData.icon
            label: modelData.label
            desc: modelData.desc
            Layout.fillWidth: true
        }
    }
}
