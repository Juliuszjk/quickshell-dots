pragma Singleton
import QtQuick
import Quickshell

// PowerActions — the session/power commands, shared by the Dashboard power menu and
// Spotlight. Lock goes through `loginctl lock-session`, so hypridle runs its
// lock_cmd (`pidof hyprlock || hyprlock`) and a second hyprlock never starts.
// Suspend mutes the output first. Lock and suspend wait a moment so the calling
// window can hide before the screen freezes.

Singleton {
    id: root

    // The menu entries, in order; `cmd` goes to run()
    readonly property var menu: [
        { label: "Lock",      icon: "", cmd: "lock"      },
        { label: "Suspend",   icon: "", cmd: "suspend"   },
        { label: "Logout",    icon: "", cmd: "logout"    },
        { label: "Hibernate", icon: "󰤄", cmd: "hibernate" },
        { label: "Reboot",    icon: "", cmd: "reboot"    },
        { label: "Shutdown",  icon: "", cmd: "shutdown"  }
    ]

    readonly property var commands: ({
        "lock":      ["loginctl", "lock-session"],
        "suspend":   ["systemctl", "suspend"],
        "hibernate": ["systemctl", "hibernate"],
        "logout":    ["hyprctl", "dispatch", "hl.dsp.exit()"],
        "reboot":    ["systemctl", "reboot"],
        "shutdown":  ["systemctl", "poweroff"]
    })

    readonly property var delayed: ["lock", "suspend", "hibernate"]

    function run(action) {
        const cmd = root.commands[action]
        if (!cmd) return
        if (action === "suspend" && Audio.sink?.audio) Audio.sink.audio.muted = true
        if (root.delayed.includes(action)) {
            pending.cmd = cmd
            pending.restart()
        } else {
            Quickshell.execDetached(cmd)
        }
    }

    Timer {
        id: pending
        property var cmd: []
        interval: 200
        onTriggered: Quickshell.execDetached(cmd)
    }
}
