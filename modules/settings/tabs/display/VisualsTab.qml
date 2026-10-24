import QtQuick
import QtQuick.Layouts
import "../../../../components/popouts"
import "../../../../components/widgets"

// VisualsTab — Display → Visuals, in three sub-tabs so none has to scroll:
// Windows (rounding, corners, gaps, border, opacity, look flags), Blur & Shadow
// and Layout (dwindle / master and their options).

ColumnLayout {
    id: root

    required property var ctx
    property int subTab: 0

    spacing: 8

    PillSelector {
        Layout.fillWidth: true
        Layout.bottomMargin: 4
        model: [{ l: "Windows", i: "󰖲", v: 0 },
                { l: "Blur & Shadow", i: "󰂵", v: 1 },
                { l: "Layout", i: "󰨝", v: 2 }]
        currentValue: root.subTab
        onSelected: function(v) { root.subTab = v }
    }

    // ── WINDOWS ───────────────────────────────────────────────────────────────
    ColumnLayout {
        visible: root.subTab === 0
        Layout.fillWidth: true
        spacing: 8

        ValueSlider {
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
            label: "Corner Smoothness"
            icon: "󰘇"
            valMin: 10; valMax: 100; valStep: 5
            currentVal: Math.round(ctx.roundingPower * 10)
            unit: ""
            displayOverride: ctx.roundingPower <= 2.05 ? "Circle" : ctx.roundingPower.toFixed(1)
            onMoved: function(v) {
                ctx.roundingPower = v / 10
                ctx.hyprSetLive("decoration:rounding_power", (v / 10).toFixed(1), ctx.themeLua)
            }
            Layout.fillWidth: true
        }

        ValueSlider {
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
            label: "Active Opacity"
            icon: "󰀭"
            valMin: 50; valMax: 100; valStep: 5
            currentVal: Math.round(ctx.activeOpacity * 100)
            unit: "%"
            onMoved: function(v) {
                ctx.activeOpacity = v / 100
                ctx.hyprSetLive("decoration:active_opacity", (v / 100).toFixed(2), ctx.themeLua)
            }
            Layout.fillWidth: true
        }

        ValueSlider {
            label: "Inactive Opacity"
            icon: "󰀭"
            valMin: 50; valMax: 100; valStep: 5
            currentVal: Math.round(ctx.inactiveOpacity * 100)
            unit: "%"
            onMoved: function(v) {
                ctx.inactiveOpacity = v / 100
                ctx.hyprSetLive("decoration:inactive_opacity", (v / 100).toFixed(2), ctx.themeLua)
            }
            Layout.fillWidth: true
        }

        Repeater {
            model: ctx.lookFlagsMap

            delegate: FlagRow {
                ctx: root.ctx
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

    // ── BLUR & SHADOW ─────────────────────────────────────────────────────────
    ColumnLayout {
        visible: root.subTab === 1
        Layout.fillWidth: true
        spacing: 8

        // The on / off switches live in Performance too; repeated here so the
        // sliders below never vanish without a reason on screen
        FlagRow {
            ctx: root.ctx
            propName: "blurOn"; hyprPath: "decoration:blur:enabled"; confFile: root.ctx.themeLua
            icon: "󰂵"; label: "Blur"; desc: "Frosted glass effect behind windows"
            Layout.fillWidth: true
        }
        FlagRow {
            ctx: root.ctx
            propName: "shadowOn"; hyprPath: "decoration:shadow:enabled"; confFile: root.ctx.themeLua
            icon: "󰘷"; label: "Shadows"; desc: "Drop shadow underneath windows"
            Layout.fillWidth: true
        }

        ValueSlider {
            visible: ctx.blurOn
            label: "Blur Size"
            icon: "󰂵"
            valMin: 1; valMax: 20; valStep: 1
            currentVal: ctx.blurSize
            unit: "px"
            onMoved: function(v) {
                ctx.blurSize = v
                ctx.hyprSetLive("decoration:blur:size", v, ctx.themeLua)
            }
            Layout.fillWidth: true
        }

        ValueSlider {
            visible: ctx.blurOn
            label: "Blur Passes"
            icon: "󰂵"
            valMin: 1; valMax: 6; valStep: 1
            currentVal: ctx.blurPasses
            unit: "×"
            onMoved: function(v) {
                ctx.blurPasses = v
                ctx.hyprSetLive("decoration:blur:passes", v, ctx.themeLua)
            }
            Layout.fillWidth: true
        }

        ValueSlider {
            visible: ctx.blurOn
            label: "Blur Vibrancy"
            icon: "󰂵"
            valMin: 0; valMax: 100; valStep: 5
            currentVal: Math.round(ctx.blurVibrancy * 100)
            unit: "%"
            onMoved: function(v) {
                ctx.blurVibrancy = v / 100
                ctx.hyprSetLive("decoration:blur:vibrancy", (v / 100).toFixed(2), ctx.themeLua)
            }
            Layout.fillWidth: true
        }

        ValueSlider {
            visible: ctx.shadowOn
            label: "Shadow Range"
            icon: "󰘷"
            valMin: 1; valMax: 40; valStep: 1
            currentVal: ctx.shadowRange
            unit: "px"
            onMoved: function(v) {
                ctx.shadowRange = v
                ctx.hyprSetLive("decoration:shadow:range", v, ctx.themeLua)
            }
            Layout.fillWidth: true
        }

        Repeater {
            model: ctx.blurFlagsMap

            delegate: FlagRow {
                ctx: root.ctx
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

    // ── LAYOUT ────────────────────────────────────────────────────────────────
    ColumnLayout {
        visible: root.subTab === 2
        Layout.fillWidth: true
        spacing: 8

        SectionHeader { variant: "label"; text: "Window Layout" }

        PillSelector {
            Layout.fillWidth: true
            model: ctx.layoutsMap
            currentValue: ctx.layoutMode
            onSelected: function(v) { ctx.setLayout(v) }
        }

        SectionHeader { visible: ctx.layoutMode === 1; variant: "label"; text: "New Window Goes To" }
        PillSelector {
            visible: ctx.layoutMode === 1
            Layout.fillWidth: true
            model: ctx.newStatusMap
            currentValue: ctx.newStatus
            onSelected: function(v) { ctx.setNewStatus(v) }
        }

        Repeater {
            model: ctx.layoutMode === 0 ? ctx.layoutFlagsMap : []

            delegate: FlagRow {
                ctx: root.ctx
                propName: modelData.prop
                hyprPath: modelData.p
                confFile: ctx.confFileFor(modelData.f)
                liveApply: modelData.live
                icon: modelData.icon
                label: modelData.label
                desc: modelData.desc
                Layout.fillWidth: true
            }
        }
    }
}
