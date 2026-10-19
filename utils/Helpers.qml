pragma Singleton
import QtQuick
import Quickshell

// Helpers — sh(cmd) wraps a string for bash -c; det(cmd) runs it detached.

Singleton {
    id: root

    function sh(cmd) { return ["bash", "-c", cmd]; }
    function det(cmd) { Quickshell.execDetached(sh(cmd)); }
}
