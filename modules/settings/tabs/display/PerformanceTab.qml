import QtQuick
import QtQuick.Layouts
import "../../../../components/popouts"

ColumnLayout {
    required property var ctx

    spacing: 8

    SectionLabel { shell: ctx.shell; sectionText: "Variable Refresh Rate" }

    PillSelector {
        Layout.fillWidth: true
        ctx: parent.ctx
        model: ctx.vrrModesMap
        currentValue: ctx.vrrMode
        onSelected: function(v) { ctx.setVrr(v) }
    }

    Rectangle { Layout.fillWidth: true; height: 1; color: ctx.shell.cBorder; opacity: 0.5 }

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
