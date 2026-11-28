import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import "."
import "../../services" as Svc

// Lock — the session lock (ext-session-lock, like hyprlock). lock() first grabs
// every monitor with grim (a locked session can't be captured), then locks; each
// screen gets a LockSurface over its blurred frame. The password goes through
// PAM with the repo's own short config (assets/pam.d/qs-lock: only pam_unix,
// no faillock), which answers faster than the full login stack and never locks
// the account out.
// Restart and shut down from the lock screen also ask for the password
// (`pendingPower`); suspend doesn't. Entry points: `quickshell:lock`, `qs ipc call lock lock`, and
// hypridle's lock_cmd. There's deliberately no unlock over IPC.

Scope {
    id: root

    readonly property string frameDir: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/qs-lock"

    property real   lockedAt:     0       // ms; notifications after it count as "while away"
    property bool   unlocking:    false   // surfaces play their exit, then the lock lets go
    property string pendingPower: ""      // "reboot" / "shutdown" waiting for the password

    // Shown by the surfaces
    property bool   checking: false
    property string error:    ""
    property int    failures: 0           // bumps on every failed try (the field shakes)

    function lock() {
        if (sessionLock.locked || grab.running) return
        // A remote VNC session would outlive the lock and keep the desktop open
        Quickshell.execDetached(["killall", "-q", "wayvnc"])
        grab.command = ["bash", "-c", "mkdir -p \"$1\" && shift && for s in \"$@\"; do grim -t ppm -o \"$s\" \"$0/$s.ppm\"; done",
                        root.frameDir, root.frameDir].concat(Quickshell.screens.map(s => s.name))
        grab.running = true
    }

    // Empty until the surface has its screen, so the Image doesn't try "/.ppm"
    function framePath(screen) { return screen?.name ? "file://" + root.frameDir + "/" + screen.name + ".ppm" : "" }

    function submit(password) {
        if (root.checking || root.unlocking || password === "") return
        root.error = ""
        root.checking = true
        pam.buffer = password
        pam.start()
    }

    function power(action) {
        if (action === "suspend") { Svc.PowerActions.run("suspend"); return }
        root.pendingPower = action
        root.error = ""
    }

    Process {
        id: grab
        // Locks even if a grab failed; the surface falls back to a plain dim
        onExited: {
            root.lockedAt     = Date.now()
            root.unlocking    = false
            root.pendingPower = ""
            root.error        = ""
            root.failures     = 0
            sessionLock.locked = true
            // Set by hand: WlSessionLock doesn't signal `locked` going back to false
            Svc.LockState.locked = true
        }
    }

    WlSessionLock {
        id: sessionLock

        LockSurface {
            lockRoot: root
        }
    }

    PamContext {
        id: pam
        property string buffer: ""
        property string lockout: ""   // faillock's "account is locked … minutes left"
        config:          "qs-lock"
        configDirectory: Quickshell.shellDir + "/assets/pam.d"

        onMessageChanged: if (/locked/i.test(message)) lockout = message.replace(/\s*\n\s*/g, " ")

        onResponseRequiredChanged: {
            if (!responseRequired) return
            respond(buffer)
            buffer = ""
        }
        onCompleted: result => {
            root.checking = false
            if (result === PamResult.Success) {
                if (root.pendingPower !== "") {
                    Svc.PowerActions.run(root.pendingPower)
                    root.pendingPower = ""
                    return
                }
                root.unlocking = true
                release.restart()
                return
            }
            root.failures++
            root.error = pam.lockout !== "" ? pam.lockout
                       : result === PamResult.MaxTries ? "Too many tries, wait a moment"
                       : "Wrong password · try again"
            pam.lockout = ""
        }
    }

    // The surfaces' exit animation, then unlock and drop the frames
    Timer {
        id: release
        interval: 520
        onTriggered: {
            sessionLock.locked = false
            Svc.LockState.locked = false
            root.unlocking = false
            Quickshell.execDetached(["rm", "-rf", root.frameDir])
        }
    }

    IpcHandler {
        target: "lock"
        function lock(): void      { root.lock() }
        function isLocked(): bool  { return sessionLock.locked }
    }
}
