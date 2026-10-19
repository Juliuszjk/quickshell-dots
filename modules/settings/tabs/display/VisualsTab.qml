import QtQuick
import QtQuick.Layouts
import "../../../../components/popouts"

ColumnLayout {
    required property var ctx

    spacing: 8

    ValueSlider {
        ctx: parent.ctx
        label: "Window Rounding"
        icon: "󰔎"
        valMin: 0; valMax: 20; valStep: 1
        currentVal: ctx.rounding
        unit: "px"
        onMoved: function(v) {
            ctx.rounding = v
            ctx.hyprSetLive("decoration:rounding", v, ctx.themeLua)
        }
        Layout.fillWidth: true
    }

    ValueSlider {
        ctx: parent.ctx
        label: "Inner Gaps"
        icon: "󰄀"
        valMin: 0; valMax: 30; valStep: 1
        currentVal: ctx.gapsIn
        unit: "px"
        onMoved: function(v) {
            ctx.gapsIn = v
            ctx.hyprSetLive("general:gaps_in", v, ctx.themeLua)
        }
        Layout.fillWidth: true
    }

    ValueSlider {
        ctx: parent.ctx
        label: "Outer Gaps"
        icon: "󰄀"
        valMin: 0; valMax: 60; valStep: 1
        currentVal: ctx.gapsOut
        unit: "px"
        onMoved: function(v) {
            ctx.gapsOut = v
            ctx.hyprSetLive("general:gaps_out", v, ctx.themeLua)
        }
        Layout.fillWidth: true
    }

    ValueSlider {
        ctx: parent.ctx
        label: "Border Size"
        icon: "󰮊"
        valMin: 0; valMax: 8; valStep: 1
        currentVal: ctx.borderSize
        unit: "px"
        onMoved: function(v) {
            ctx.borderSize = v
            ctx.hyprSetLive("general:border_size", v, ctx.themeLua)
        }
        Layout.fillWidth: true
    }

    ValueSlider {
        ctx: parent.ctx
        label: "Active Opacity"
        icon: "󰀭"
        valMin: 50; valMax: 100; valStep: 5
        currentVal: Math.round(ctx.activeOpacity * 100)
        unit: "%"
        onMoved: function(v) {
            ctx.activeOpacity = v / 100
            ctx.hyprSetLive("decoration:active_opacity", (v / 100).toFixed(1), ctx.themeLua)
        }
        Layout.fillWidth: true
    }

    ValueSlider {
        ctx: parent.ctx
        label: "Inactive Opacity"
        icon: "󰀭"
        valMin: 50; valMax: 100; valStep: 5
        currentVal: Math.round(ctx.inactiveOpacity * 100)
        unit: "%"
        onMoved: function(v) {
            ctx.inactiveOpacity = v / 100
            ctx.hyprSetLive("decoration:inactive_opacity", (v / 100).toFixed(1), ctx.themeLua)
        }
        Layout.fillWidth: true
    }

    Repeater {
        model: ctx.lookFlagsMap

        delegate: FlagRow {
            ctx: parent.ctx
            propName: modelData.prop
            hyprPath: modelData.p
            confFile: ctx.confFileFor("l")
            liveApply: modelData.live
            icon: modelData.icon
            label: modelData.label
            desc: modelData.desc
            Layout.fillWidth: true
        }
    }
}
