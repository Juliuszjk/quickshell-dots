import QtQuick
import QtQuick.Layouts
import "../../../../components/popouts"
import "../../../../theme.js" as Theme
import "../../../../components/widgets"

// PerformanceTab — Display → Performance: VRR mode and rendering flags.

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
