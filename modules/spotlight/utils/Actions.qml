import QtQuick
import Quickshell
import "../../../services" as Svc

// Actions — runs the selected Spotlight result: copy, restore from clipboard
// history, focus a window, launch an app, kill a process, tools, power actions…
// Help entries and the emoji skin-tone menu need the input, so Content handles
// those before calling run().
Item {
    id: root

    required property var spotlight
    required property var search

    function execAndNotify(cmdArray, notifyTitle, notifyBody) {
        Quickshell.execDetached(["env", "-u", "MALLOC_CONF"].concat(cmdArray))  // see AppEngine.launch
        if (notifyTitle)
            Quickshell.execDetached(["notify-send", "-a", "Spotlight", "-t", "1500", notifyTitle, notifyBody || ""])
        spotlight._hide()
    }

    function copyToClipboard(text, notifyTitle, notifyBody) {
        // Passed as an argument, never through a shell, so quotes in the text are safe
        execAndNotify(["wl-copy", "--", text], notifyTitle, notifyBody)
    }

    // Spotlight hides first, so the paste target has focus back while the GIF downloads
    function pickGif(gifUrl, usedUrl) {
        spotlight._hide()
        Quickshell.execDetached([Quickshell.shellDir + "/scripts/gif-copy", gifUrl, usedUrl])
    }

    function run(item) {
        switch (item.type) {
        case "calc":
        case "translate":
        case "translate_dict":
            copyToClipboard(item.action, "Copied to clipboard")
            break

        case "clip_text":
        case "clip_image":
            // A stale id would pipe nothing into wl-copy and wipe the clipboard
            execAndNotify(["bash", "-c", "if cliphist list | grep -q \"^$0\t\"; then cliphist decode \"$0\" | wl-copy && notify-send -a Spotlight -t 1500 'Clipboard Restored' 'Item copied to your clipboard'; "
                         + "else notify-send -a Spotlight -t 1500 'Clipboard entry gone' 'It is no longer in the history'; fi", item.action])
            break

        case "ssh":
            execAndNotify(["kitty", "--class", "ssh-float", "-e", "ssh", item.action])
            break

        case "claude":
            search.claude.launch(item.action)
            spotlight._hide()
            break

        case "window":
            execAndNotify(search.windows.focusCommand(item.action, item.workspace))
            break

        case "process":
            execAndNotify(["bash", "-c", item.action], "Process Killed", item.name)
            break

        case "app":
            search.apps.trackUsage(item.name)
            search.apps.launch(item.action)
            spotlight._hide()
            break

        case "web":
            execAndNotify(["bash", "-c", item.action])
            break

        // Spotlight hides first, so slurp / hyprpicker / the file dialog aren't covered.
        // Hiding clears the results model `item` belongs to, so read it before
        case "tool": {
            const action = item.action
            spotlight._hide()
            if (action.startsWith("webapp:")) {
                search.webApps.add(action.slice(7))
                Quickshell.execDetached(["env", "-u", "MALLOC_CONF", "launch-webapp", action.slice(7)])
            } else if (action.startsWith("term:")) {
                // Held open at a shell prompt, so the script's result stays readable
                Quickshell.execDetached(["env", "-u", "MALLOC_CONF", "kitty", "--class", "spotlight-term",
                                         "--hold", "-e", action.slice(5)])
            } else {
                const script = Quickshell.shellDir + "/scripts/" + action
                Quickshell.execDetached(["bash", "-c", "sleep 0.25; exec \"$0\"", script])
            }
            break
        }

        case "power":
            Svc.PowerActions.run(item.action)
            spotlight._hide()
            break

        case "emoji":
            search.emoji.trackUsage(item.action)
            copyToClipboard(item.action, "Copied", item.action)
            break

        case "emoji_tone":
            search.emoji.trackUsage(search.activeEmojiAction)
            copyToClipboard(item.action, "Copied", item.action)
            break
        }
    }
}
