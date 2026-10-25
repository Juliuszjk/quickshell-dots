pragma Singleton
import QtQuick
import Quickshell

// LockState — whether the session lock is up, mirrored here by modules/lock so
// views under it can pause what nobody sees (the bar's track ring and bars).

Singleton {
    id: root

    property bool locked: false
}
