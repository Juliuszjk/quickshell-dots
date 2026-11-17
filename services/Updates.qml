pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Updates — pending package updates from the repositories (checkupdates), the
// AUR (yay -Qua) and Flatpak (flatpak remote-ls --updates), checked every 30 min
// and on check(). Repository packages that want a restart afterwards (kernel,
// graphics, compositor…) are flagged and listed first.
// startUpdate(password) runs them all in the background (scripts/qs-update: one
// sudo session, the password only ever on the helper's stdin); the run reports
// through its log, so it outlives the shell and shows again after a restart.
// openTerminal() runs the plain `yay -Syu && flatpak update` in kitty instead.
// A run can hold packages back (pacman/yay --ignore): the kernel and graphics
// drivers when skipKernel is on, and after a failed run the packages it
// stopped on (retryWithout()).

Singleton {
    id: root

    readonly property int    updateInterval: 1800000
    readonly property bool   checking: poll.busy

    // [{ name, from, to, restart }], restart ones first; Flatpak: from is ""
    readonly property var    repo:    poll.value?.repo    ?? []
    readonly property var    aur:     poll.value?.aur     ?? []
    readonly property var    flatpak: poll.value?.flatpak ?? []
    readonly property var    restart: repo.filter(p => p.restart)
    readonly property int    total:   repo.length + aur.length + flatpak.length
    property date            checkedAt

    // Packages whose new version only takes effect after a restart or re-login;
    // a superset of CachyOS's own cachyos-reboot-required hook, so the panel
    // never misses a restart the system notification asks for
    readonly property var restartRe: /^(linux(?![\w.+-]*-(headers|docs)$)(-[\w.+-]+)?|[\w-]+-ucode|systemd[\w-]*|glibc|(lib32-)?mesa|(lib32-)?nvidia[\w-]*|hyprland|(egl-)?wayland|dbus|networkmanager|quickshell|cryptsetup|btrfs-progs|e2fsprogs|xfsprogs|xf86-video-[\w-]+|xorg-server[\w-]*|xorg-fonts[\w-]*|mkinitcpio[\w-]*|booster[\w-]*|dracut[\w-]*|winesync-dkms)$/

    // ── HELD BACK ─────────────────────────────────────────────────────────────
    // The kernel, its headers and modules, firmware, microcode and the NVIDIA
    // driver: safe to postpone together, as they only matter after a restart.
    // Repository only (AUR names like linux-wallpaperengine would match too)
    readonly property var kernelRe: /^(linux(?!-api-headers$)(-[\w.+-]+)?|[\w-]+-ucode|(lib32-)?(opencl-)?nvidia[\w-]*)$/
    readonly property var kernelPkgs: repo.filter(p => kernelRe.test(p.name))
    property bool skipKernel: false
    property var  retryIgnore: []        // what the last failed run stopped on
    readonly property var ignored: [...new Set([...(skipKernel ? kernelPkgs.map(p => p.name) : []),
                                                ...retryIgnore])]

    function check() { poll.poll() }

    // ── BACKGROUND RUN ────────────────────────────────────────────────────────
    readonly property string helper: Quickshell.shellDir + "/scripts/qs-update"
    readonly property string runLog: Quickshell.env("XDG_RUNTIME_DIR") + "/qs-update.log"

    // The run as its log tells it (see parseRun), null before the first one
    readonly property var run: parseRun(logText)
    property string logText: ""
    property bool   authing: false       // sudo is checking the password
    property bool   interrupted: false   // the log stops mid-run and its helper is gone
    signal wrongPassword(string message)

    // idle, download, repo, aur, flatpak, done, error
    readonly property string phase: {
        const r = root.run
        if (!r || !r.authOk || r.dismissed) return "idle"
        if (r.done)  return "done"
        if (r.error || root.interrupted) return "error"
        if (r.stage === "repo" && r.repoN === 0) return "download"
        return r.stage || "download"
    }
    readonly property bool running: ["download", "repo", "aur", "flatpak"].includes(phase)
    readonly property bool busy:    authing || running
    readonly property bool inTerminal: termProc.running
    readonly property bool active: phase !== "idle"            // the panel shows the run
    readonly property int  runTotal: run ? run.repo.length + run.aur.length + run.flatpak.length : 0
    readonly property int  runDone:  run ? run.repoN + run.aurN + run.flatN : 0
    // What runs now: "upgrading libnm", "downloading 1.40 GiB"
    readonly property string current: {
        const r = root.run
        switch (root.phase) {
        case "download": return r.download ? qsTr("downloading %1").arg(r.download) : qsTr("downloading")
        case "repo":     return qsTr("upgrading %1").arg(r.last)
        case "aur":      return r.last ? qsTr("building %1").arg(r.last) : ""
        case "flatpak":  return r.last ? qsTr("updating %1").arg(r.last) : ""
        }
        return ""
    }
    // Restart packages this run has installed (kept after the panel was closed)
    readonly property var  restartDone: run && run.authOk && !busy
                                        ? run.repo.filter(p => p.restart && (run.repoComplete || run.started[p.name])) : []
    readonly property bool restartNeeded: restartDone.length > 0
    readonly property string errorText: !run ? "" : root.interrupted ? qsTr("the update was interrupted")
                                                                       : run.errMsg

    // The panel's snapshot goes along, so the log also holds what the run is about
    function startUpdate(password) {
        if (root.busy || termProc.running || !password) return
        root.authing = true
        root.interrupted = false
        starter.running = true
        const ignore = root.ignored.length ? "\n#ignore\n" + root.ignored.join("\n") + "\n" : ""
        starter.write(password + "\n" + poll.text + ignore)
        starter.stdinEnabled = false
    }
    function dismiss() {
        if (root.busy) return
        root.interrupted = false
        root.retryIgnore = []
        Quickshell.execDetached([root.helper, "--dismiss"])
    }
    // Back to Update all with what the failed run stopped on (and what an earlier
    // retry held back) left out; the kernel stays up to skipKernel. False: no retry
    function retryWithout() {
        const r = root.run
        if (root.busy || !r || !r.failed.length) return false
        const ignore = [...new Set([...r.ignore.filter(n => !root.kernelRe.test(n)), ...r.failed])]
        root.dismiss()
        root.retryIgnore = ignore
        return true
    }
    function openTerminal() {
        root.dismiss()
        if (!termProc.running) termProc.running = true
    }

    Process {
        id: starter
        command:      [root.helper]
        stdinEnabled: true
        // 0: sudo took the password (the run goes on, detached), 1: wrong
        onExited: code => {
            root.authing = false
            starter.stdinEnabled = true
            logView.reload()
            if (code === 1) root.wrongPassword(qsTr("Wrong password, try again"))
            else if (code === 2) root.wrongPassword(qsTr("Another update is running"))
            else if (code !== 0) root.wrongPassword(qsTr("Couldn't start the update"))
        }
    }

    Process {
        id: termProc
        command: ["kitty", "-e", "fish", "-ic", "yay -Syu && flatpak update; and exit"]
    }

    FileView {
        id: logView
        path:         root.runLog
        watchChanges: true
        printErrors:  false
        onFileChanged: if (!reloadTimer.running) reloadTimer.start()
        onLoaded:      { root.logText = logView.text(); root.checkHelper() }
        onLoadFailed:  root.logText = ""
    }
    // pacman can print many packages a second: one parse per burst
    Timer { id: reloadTimer; interval: 100; onTriggered: logView.reload() }

    // A run found mid-way when the shell starts, and now and then while it
    // runs: is its helper still there? (killed or crashed, it never ends the log)
    property bool helperChecked: false
    function checkHelper() {
        if (root.helperChecked || !root.run) return
        root.helperChecked = true
        root.pingHelper()
    }
    function pingHelper() {
        if (root.run && root.run.pid && root.running && !pidCheck.running)
            pidCheck.exec(["kill", "-0", String(root.run.pid)])
    }
    Timer {
        interval: 30000
        repeat:   true
        running:  root.running
        onTriggered: root.pingHelper()
    }
    Process {
        id: pidCheck
        onExited: code => root.interrupted = code !== 0
    }

    // The log: the snapshot (as the check prints it), "#events", then one event
    // a line from scripts/qs-update
    function parseRun(text) {
        const at = text.indexOf("#events\n")
        if (at < 0) return null
        const lists = root.parse(text.slice(0, at))
        const r = {
            repo: lists.repo, aur: lists.aur, flatpak: lists.flatpak,
            pid: 0, authOk: false, stage: "", download: "", last: "",
            started: ({}), repoN: 0, repoComplete: false,
            aurState: ({}), aurN: 0, flatState: ({}), flatN: 0,
            ignore: lists.ignore, failed: [], done: false, error: false, errStage: "", errMsg: "", dismissed: false
        }
        const has = (list, n) => list.some(p => p.name === n)
        const finishRun = (state, from, to) => {
            for (const k in state) if (state[k] === from) state[k] = to
        }
        for (const line of text.slice(at + 8).split("\n")) {
            const sp  = line.indexOf(" ")
            const ev  = sp < 0 ? line : line.slice(0, sp)
            const arg = sp < 0 ? "" : line.slice(sp + 1)
            switch (ev) {
            case "pid":      r.pid = parseInt(arg); break
            case "auth-ok":  r.authOk = true; break
            case "download": r.download = arg; break
            case "stage":
                if (r.stage === "repo") r.repoComplete = true
                if (r.stage === "aur")  finishRun(r.aurState, "run", "ok")
                r.stage = arg
                r.last  = ""
                break
            case "pkg":
                if (r.stage === "repo" && has(r.repo, arg) && !r.started[arg]) {
                    r.started[arg] = true
                    r.repoN++
                    r.last = arg
                } else if (r.stage === "aur" && has(r.aur, arg)) {
                    r.aurState[arg] = "ok"
                }
                break
            case "make":
                // The one built before is through: yay installs in batches
                finishRun(r.aurState, "run", "ok")
                if (has(r.aur, arg)) r.aurState[arg] = "run"
                r.last = arg
                break
            case "fail-pkg":
                if (has(r.aur, arg)) r.aurState[arg] = "bad"
                if (!r.failed.includes(arg)) r.failed.push(arg)
                break
            case "flat":
                finishRun(r.flatState, "run", "ok")
                if (has(r.flatpak, arg)) r.flatState[arg] = "run"
                r.last = arg
                break
            case "error": {
                const s2 = arg.indexOf(" ")
                r.error    = true
                r.errStage = s2 < 0 ? arg : arg.slice(0, s2)
                r.errMsg   = s2 < 0 ? "" : arg.slice(s2 + 1)
                break
            }
            case "done":      r.done = true; break
            case "dismissed": r.dismissed = true; break
            }
        }
        if (r.done) {
            r.repoComplete = true
            for (const p of r.aur)     if (r.aurState[p.name] !== "bad") r.aurState[p.name] = "ok"
            for (const p of r.flatpak) r.flatState[p.name] = "ok"
        }
        if (r.repoComplete) r.repoN = r.repo.length
        for (const k in r.aurState)  if (r.aurState[k] === "ok")  r.aurN++
        for (const k in r.flatState) if (r.flatState[k] === "ok") r.flatN++
        return r
    }

    function parse(out) {
        const res = { repo: [], aur: [], flatpak: [], ignore: [] }
        let list = null
        for (const line of String(out ?? "").split("\n")) {
            if (line.startsWith("#")) { list = res[line.slice(1).trim()] ?? null; continue }
            if (!list || !line.trim()) continue
            if (list === res.ignore) { list.push(line.trim()); continue }
            if (list === res.flatpak) {
                // application, version, branch (tab-separated); the version may be empty
                const [id, ver, branch] = line.split("\t").map(s => (s ?? "").trim())
                if (id && id !== "Application ID") list.push({ name: id, from: "", to: ver || branch || "", restart: false })
                continue
            }
            const m = line.match(/^(\S+)\s+(\S+)\s+->\s+(\S+)/)
            if (m) list.push({ name: m[1], from: m[2], to: m[3], restart: list === res.repo && root.restartRe.test(m[1]) })
        }
        res.repo.sort((a, b) => (b.restart - a.restart) || a.name.localeCompare(b.name))
        return res
    }

    CommandPoll {
        id: poll
        interval: root.updateInterval
        // Paused while updating; restarting checks at once (triggeredOnStart),
        // so the counts are fresh as soon as a run ends
        running:  !termProc.running && !root.running
        // While pacman holds its lock the last result is shown again
        command: ["bash", "-c", `
            cache=/tmp/qs_updates
            if [ -e /var/lib/pacman/db.lck ]; then cat "$cache" 2>/dev/null; exit 0; fi
            {
                echo "#repo";    checkupdates 2>/dev/null
                echo "#aur";     yay -Qua 2>/dev/null
                echo "#flatpak"; flatpak remote-ls --updates --columns=application,version,branch 2>/dev/null
            } | tee "$cache"
        `]
        parse: function(o) { return root.parse(o) }
        onUpdated: root.checkedAt = new Date()
    }
}
