pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Private — personal values loaded from private/private.json (git-ignored).
// Falls back to the defaults below when the file is missing.
// Template: private/private.example.json

Singleton {
    readonly property alias profileName:   adapter.profileName
    readonly property alias calendarEmail: adapter.calendarEmail
    readonly property alias spotifyClientId: adapter.spotifyClientId

    FileView {
        path: Quickshell.shellDir + "/private/private.json"
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: adapter
            property string profileName:   "User"
            property string calendarEmail: ""
            property string spotifyClientId: ""
        }
    }
}
