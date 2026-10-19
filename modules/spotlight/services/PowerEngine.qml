import QtQuick

// PowerEngine — provides power/session actions for Spotlight.
// Results are rendered with Nerd Font icons via ResultDelegate.
Item {
    id: root

    // ── CONFIG ────────────────────────────────────────────────────────────────
    readonly property var commands: [
        { name: "Shutdown", iconText: "",  action: "systemctl poweroff"     },
        { name: "Reboot",   iconText: "",  action: "systemctl reboot"       },
        // Add a tiny delay to let Spotlight hide before freezing the compositor state
        { name: "Sleep",    iconText: "⏾", action: "sleep 0.2 && systemctl suspend"       },
        { name: "Lock",     iconText: "",  action: "sleep 0.2 && loginctl lock-session"  },
        { name: "Log Out",  iconText: "",  action: "hyprctl dispatch \"hl.dsp.exit()\""  }
      ]

    // ── SEARCH ────────────────────────────────────────────────────────────────
    // isExplicit = true:  dedicated /p mode — show all on empty query
    // isExplicit = false: global mode — require 2+ chars to reduce noise
    function search(query, limit, isExplicit = false) {
        const q = query.trim().toLowerCase()
        if (!isExplicit && q.length < 2) return []
        return root.commands
            .filter(cmd => (isExplicit && q === "") || cmd.name.toLowerCase().startsWith(q))
            .slice(0, limit)
            .map(cmd => ({ name: cmd.name, iconText: cmd.iconText, action: cmd.action, type: "power" }))
    }
}
