import QtQuick
import Quickshell

pragma Singleton

// AvatarState — path and URL of the profile picture; refreshAvatar() reloads it
// after it was replaced (cache-busting query).

Singleton {
    id: sharedState

    readonly property string avatarPath: Quickshell.shellDir + "/assets/profile.jpg"
    property string avatarUrl: "file://" + avatarPath

    function refreshAvatar() {
        // Force QML to re-render the image by breaking the cache with a timestamp
        avatarUrl = "file://" + avatarPath + "?t=" + Date.now();
    }
}
