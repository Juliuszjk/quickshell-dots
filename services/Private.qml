pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Private — personal values loaded from private/private.json (git-ignored).
// Falls back to the defaults below when the file is missing; a file that isn't
// valid JSON (a missing comma after an edit) also falls back, with a notification.
// Template: private/private.example.json

Singleton {
    readonly property alias profileName:     adapter.profileName
    readonly property alias calendarEmail:   adapter.calendarEmail
    readonly property alias spotifyClientId: adapter.spotifyClientId
    readonly property alias reactionsUrl:    adapter.reactionsUrl
    readonly property alias usosPlanUrl:     adapter.usosPlanUrl

    FileView {
        id: file
        path: Quickshell.shellDir + "/private/private.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { JSON.parse(file.text()) }
            catch (e) {
                Quickshell.execDetached(["notify-send", "-a", "Quickshell", "-u", "critical",
                                         "private.json is not valid JSON", String(e.message)])
            }
        }

        JsonAdapter {
            id: adapter
            property string profileName:     "User"
            property string calendarEmail:   ""
            property string spotifyClientId: ""
            property string reactionsUrl:    ""
            property string usosPlanUrl:     ""
        }
    }
}
