pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Updates — pending package update count (checkupdates, every 30 min) and
// startUpdate(), which runs yay and flatpak in kitty.

Singleton {
    id: root

    readonly property int updateInterval: 1800000
    property alias running: updateProc.running
    property alias count: poll.value
    property alias updateProc: updateProc
    property alias updates: poll

    function startUpdate() {
        if (!running) updateProc.running = true;
    }

    Process {
        id: updateProc
        command: ["kitty", "-e", "fish", "-ic", "yay -Syu && flatpak update; and exit"]
        onRunningChanged: if (!running) poll.poll()
    }

    CommandPoll {
        id: poll
        interval: updateProc.running ? 999999999 : root.updateInterval
        command: ["bash", "-c", `
            if [ -e /var/lib/pacman/db.lck ]; then
                cat /tmp/qs_updates_count 2>/dev/null || echo 0; exit 0
            fi
            n=$(checkupdates 2>/dev/null | wc -l)
            echo "$n" | tee /tmp/qs_updates_count
        `]
        parse: function(o) { return String(o ?? "").trim() }
    }

    Timer { interval: 15000; running: true; repeat: false; onTriggered: if (!updateProc.running) poll.poll() }
}
