import QtQuick
import Quickshell

// Shared exec / clipboard helpers for Spotlight result actions.
Item {
    id: root

    required property var spotlight

    function execAndNotify(cmdArray, notifyTitle, notifyBody) {
        Quickshell.execDetached(cmdArray)
        if (notifyTitle)
            Quickshell.execDetached(["notify-send", "-a", "Spotlight", "-t", "1500", notifyTitle, notifyBody || ""])
        spotlight._hide()
    }

    function copyToClipboard(text, notifyTitle, notifyBody) {
        execAndNotify(["bash", "-c", "echo -n '" + text + "' | wl-copy"], notifyTitle, notifyBody)
    }
}
