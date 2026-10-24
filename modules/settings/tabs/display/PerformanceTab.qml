import QtQuick
import QtQuick.Layouts
import "../../../../components/popouts"
import "../../../../components/widgets"

// PerformanceTab — Display → Performance: VRR, direct scanout and rendering flags.

ColumnLayout {
    required property var ctx

    spacing: 8

    SectionHeader { variant: "label"; text: "Variable Refresh Rate" }

    PillSelector {
        Layout.fillWidth: true
        model: ctx.vrrModesMap
        currentValue: ctx.vrrMode
        onSelected: function(v) { ctx.setVrr(v) }
    }

    SectionHeader { variant: "label"; text: "Direct Scanout" }
    PillSelector {
        Layout.fillWidth: true
        model: ctx.scanoutModesMap
        currentValue: ctx.scanoutMode
        onSelected: function(v) { ctx.setScanout(v) }
    }

    Separator {}

    Repeater {
        model: ctx.perfFlagsMap

        delegate: FlagRow {
            ctx: parent.ctx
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
