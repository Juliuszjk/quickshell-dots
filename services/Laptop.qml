pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Laptop — Lenovo/Legion switches for Dashboard → Tools: battery care (the
// firmware's conservation mode, charging stops at ~80%), Fn lock and the
// touchpad. The sysfs files belong to root, so writes go through `sudo tee`
// (NOPASSWD, as for the power profile). They can't be watched and Fn+Esc flips
// Fn lock in firmware, so both are reread every 0.5 s (two tiny reads, no
// process). The touchpad shares its state file with the TouchPad key script.

Singleton {
    id: root

    readonly property string acpiDir:       "/sys/bus/platform/drivers/ideapad_acpi/VPC2004:00"
    readonly property string touchpadState: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/touchpad.status"

    readonly property bool hasAcpi:     careFile.loaded
    readonly property bool batteryCare: careFile.text().trim() === "1"
    readonly property bool fnLock:      fnFile.text().trim() === "1"
    readonly property bool touchpad:    padFile.text().trim() !== "disabled"

    function refresh() { careFile.reload(); fnFile.reload() }

    function writeAcpi(name, on) {
        Quickshell.execDetached(["bash", "-c", "echo $1 | sudo -n tee \"$2\" >/dev/null", "laptop",
                                 on ? "1" : "0", root.acpiDir + "/" + name])
        reread.restart()
    }
    function setBatteryCare(on) { writeAcpi("conservation_mode", on) }
    function setFnLock(on)      { writeAcpi("fn_lock", on) }
    function setTouchpad(on) {
        Quickshell.execDetached(["bash", "-c",
            "hyprctl keyword input:touchpad:enabled $1 >/dev/null && echo $2 > \"$3\"", "touchpad",
            on ? "true" : "false", on ? "enabled" : "disabled", root.touchpadState])
    }

    // sysfs changes after the write lands
    Timer { id: reread; interval: 300; onTriggered: root.refresh() }
    Timer { interval: 500; repeat: true; running: true; onTriggered: root.refresh() }

    FileView { id: careFile; path: root.acpiDir + "/conservation_mode"; printErrors: false; blockLoading: true }
    FileView { id: fnFile;   path: root.acpiDir + "/fn_lock";           printErrors: false; blockLoading: true }
    FileView {
        id: padFile
        path:         root.touchpadState
        watchChanges: true
        printErrors:  false
        onFileChanged: reload()
    }
}
