pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    function sh(cmd) { return ["bash", "-c", cmd]; }
    function det(cmd) { Quickshell.execDetached(sh(cmd)); }
}
