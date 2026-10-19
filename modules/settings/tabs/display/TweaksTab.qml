import QtQuick
import QtQuick.Layouts
import "../../../../components/popouts"

ColumnLayout {
    required property var ctx

    spacing: 8

    SectionLabel { shell: ctx.shell; sectionText: "Hypridle Timers" }

    ValueSlider {
        ctx: parent.ctx
        label: "Screen Dim"
        icon: "󰃠"
        valMin: 60; valMax: 3600; valStep: 60
        currentVal: ctx.idleDim
        unit: "s"
        displayOverride: (ctx.idleDim / 60).toFixed(1) + " min"
        onMoved: function(v) {
            ctx.idleDim = v
            ctx.setIdleTimeout("=== MONITOR DIM ===", v)
        }
        Layout.fillWidth: true
    }

    ValueSlider {
        ctx: parent.ctx
        label: "Lock Screen"
        icon: "󰌾"
        valMin: 60; valMax: 3600; valStep: 60
        currentVal: ctx.idleLock
        unit: "s"
        displayOverride: (ctx.idleLock / 60).toFixed(1) + " min"
        onMoved: function(v) {
            ctx.idleLock = v
            ctx.setIdleTimeout("=== LOCKSCREEN ===", v)
        }
        Layout.fillWidth: true
    }

    ValueSlider {
        ctx: parent.ctx
        label: "Screen Off"
        icon: "󰍹"
        valMin: 60; valMax: 3600; valStep: 60
        currentVal: ctx.idleOff
        unit: "s"
        displayOverride: (ctx.idleOff / 60).toFixed(1) + " min"
        onMoved: function(v) {
            ctx.idleOff = v
            ctx.setIdleTimeout("=== TURN OFF SCREEN ===", v)
        }
        Layout.fillWidth: true
    }

    Rectangle { Layout.fillWidth: true; height: 1; color: ctx.shell.cBorder; opacity: 0.5 }

    SectionLabel { shell: ctx.shell; sectionText: "System Tweaks" }

    Repeater {
        model: ctx.tweakFlagsMap

        delegate: FlagRow {
            ctx: parent.ctx
            propName: modelData.prop
            hyprPath: modelData.p
            confFile: ctx.confFileFor("h")
            liveApply: modelData.live
            icon: modelData.icon
            label: modelData.label
            desc: modelData.desc
            Layout.fillWidth: true
        }
    }
}
