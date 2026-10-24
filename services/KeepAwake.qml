pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// KeepAwake — holds an idle inhibitor (systemd-inhibit, which hypridle honours)
// so the screen neither dims nor locks. set(minutes) turns it on for that long
// (0 = until turned off); the inhibitor process ends with the shell.

Singleton {
    id: root

    property bool active:   false
    property int  minutes:  0      // the chosen length, 0 = no limit
    property int  leftMin:  0      // minutes left when limited

    function set(min) {
        root.minutes = min
        root.leftMin = min
        root.active  = true
    }
    function toggle() { root.active ? (root.active = false) : root.set(root.minutes) }

    Process {
        running: root.active
        command: ["setpriv", "--pdeathsig", "TERM", "--",
                  "systemd-inhibit", "--what=idle", "--who=Quickshell", "--why=Keep awake", "--mode=block",
                  "sleep", "infinity"]
    }

    Timer {
        interval: 60000
        repeat:   true
        running:  root.active && root.minutes > 0
        onTriggered: {
            root.leftMin--
            if (root.leftMin <= 0) root.active = false
        }
    }
}
