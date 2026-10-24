pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Updates — pending package update count (checkupdates, every 30 min) and
// startUpdate(), which runs yay and flatpak in kitty.

Singleton {
    id: root

    readonly property int    updateInterval: 1800000
    readonly property bool   running: updateProc.running
    readonly property string count:   poll.value ?? ""

    function startUpdate() {
        if (!running) updateProc.running = true;
    }

    Process {
        id: updateProc
        command: ["kitty", "-e", "fish", "-ic", "yay -Syu && flatpak update; and exit"]
    }

    CommandPoll {
        id: poll
        interval: root.updateInterval
        // Paused while updating; restarting checks at once (triggeredOnStart)
        running:  !updateProc.running
        command: ["bash", "-c", `
            if [ -e /var/lib/pacman/db.lck ]; then
                cat /tmp/qs_updates_count 2>/dev/null || echo 0; exit 0
            fi
            n=$(checkupdates 2>/dev/null | wc -l)
            echo "$n" | tee /tmp/qs_updates_count
        `]
        parse: function(o) { return String(o ?? "").trim() }
    }
}
