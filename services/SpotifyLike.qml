pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// SpotifyLike — "liked" state of Spotify's current track through the Web API
// (scripts/spotify-like). MPRIS has no like call, so the track id comes from its
// metadata and the script talks to /me/library. Checks only while `running` (the
// Dashboard binds it to being open). toggle() flips the heart at once and
// reverts if the request fails; without a sign-in it starts the browser login.

Singleton {
    id: root

    readonly property string script: Quickshell.shellDir + "/scripts/spotify-like"

    // ── STATE ─────────────────────────────────────────────────────────────────
    property bool running: false

    // Configured = a client id in private.json; signedIn turns false on "noauth"
    readonly property bool configured: Private.spotifyClientId !== ""
    property bool signedIn:  true
    property bool liked:     false
    property bool known:     false   // `liked` belongs to `trackId`
    property bool busy:      false
    property bool loggingIn: false

    // "/com/spotify/track/<id>" → "<id>". Not anchored at the end: an object-path
    // trackid (Soloist's MPRIS bridge) stringifies as `QVariant(QDBusObjectPath, …("…"))`
    readonly property string trackId: {
        const raw = String(Media.spotify?.metadata?.["mpris:trackid"] ?? "")
        const m = raw.match(/track[/:]([A-Za-z0-9]{22})(?![A-Za-z0-9])/)
        return m ? m[1] : ""
    }

    // Liked Songs changed through the heart: track `id` was saved (`on`) or removed
    signal likedSaved(string id, bool on)

    onTrackIdChanged: { root.known = false; root.liked = false; root.check() }
    onRunningChanged: if (running && !root.known) root.check()

    // ── PUBLIC API ────────────────────────────────────────────────────────────
    function check() {
        if (!root.running || !root.configured || root.trackId === "") return
        // A check for an earlier track still runs: this one follows it
        if (checkProc.running) { recheck.restart(); return }
        checkProc.forId = root.trackId
        checkProc.command = [root.script, "check", root.trackId]
        checkProc.running = true
    }

    function toggle() {
        if (!root.configured) return
        if (!root.signedIn) { root.login(); return }
        if (root.trackId === "" || setProc.running) return
        root.liked = !root.liked   // optimistic
        root.busy  = true
        setProc.forId = root.trackId
        setProc.command = [root.script, root.liked ? "save" : "remove", root.trackId]
        setProc.running = true
    }

    function login() {
        if (loginProc.running) return
        root.loggingIn = true
        loginProc.running = true
    }

    // ── PROCESSES ─────────────────────────────────────────────────────────────
    function handle(out, forId, revert) {
        out = out.trim()
        // A failed change reverts the heart only while it still shows that track
        revert = revert && forId === root.trackId
        if (out === "noauth") { root.signedIn = false; if (revert) root.liked = !root.liked; return }
        if (out === "true" || out === "false") {
            root.signedIn = true
            if (forId === root.trackId) { root.liked = out === "true"; root.known = true }
            return
        }
        if (revert) root.liked = !root.liked
        console.warn("SpotifyLike:", out)
    }

    Timer {
        id: recheck
        interval: 200
        onTriggered: if (!root.known) root.check()
    }

    Process {
        id: checkProc
        property string forId: ""
        stdout: StdioCollector { onStreamFinished: root.handle(text, checkProc.forId, false) }
    }

    Process {
        id: setProc
        property string forId: ""
        stdout: StdioCollector {
            onStreamFinished: {
                root.busy = false
                root.handle(text, setProc.forId, true)
                if (text.trim() === "true" || text.trim() === "false") root.likedSaved(setProc.forId, text.trim() === "true")
            }
        }
    }

    Process {
        id: loginProc
        command: [root.script, "login"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.loggingIn = false
                if (text.trim() === "ok") {
                    root.signedIn = true
                    root.known    = false
                    root.check()
                } else {
                    Quickshell.execDetached(["notify-send", "-a", "Spotify", "Spotify sign-in failed", text.trim()])
                }
            }
        }
    }
}
