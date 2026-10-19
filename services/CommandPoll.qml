import QtQuick
import Quickshell.Io

QtObject {
    id: root

    property int  interval: 1000
    property var  command:  []
    property var  parse:    function(out) { return String(out ?? "").trim() }
    property bool running:  true

    property var    value: null
    property string text:  ""
    property bool   busy:  false

    signal updated()

    function poll() {
        if (!root.running) return
        if (root.busy)     return
        if (!root.command || root.command.length === 0) return
        root.busy = true
        proc.exec(root.command)
    }

    property Process proc: Process {
        stdout: StdioCollector {
            onStreamFinished: {
                root.text = String(this.text ?? "")
                const parsed = root.parse(root.text)
                if (parsed !== root.value) {
                    root.value = parsed
                    root.updated()
                }
                root.busy = false
            }
        }
        onExited: root.busy = false
    }

    property Timer timer: Timer {
        interval:         Math.max(50, root.interval)
        repeat:           true
        running:          root.running
        triggeredOnStart: true
        onTriggered:      root.poll()
    }
}
