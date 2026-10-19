pragma Singleton
import QtQuick
import Quickshell

Item {
    id: root

    function sh(cmd) { return ["bash", "-c", cmd]; }
    function det(cmd) { Quickshell.execDetached(sh(cmd)); }
}
