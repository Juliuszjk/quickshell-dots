pragma Singleton
import QtQuick
import Quickshell.Hyprland
import "../utils"

Item {
    id: root

    property alias wsMap: hyCache.wsMap
    property alias hyCache: hyCache
    property int activeWsId: Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1

    function getIcon(cls, title) {
        const c = (cls || "").toLowerCase()
        const t = (title || "").toLowerCase()

        for (const entry of Icons.iconMap) {
            if (entry.keys.some(k => c.includes(k))) {
                if (c.includes("kitty") || c.includes("alacritty") || c.includes("foot")) {
                    const cliApps = ["yazi:", "btop", "- n", "nvim", "vim", "systemmonitor", "usage"]
                    for (const cliEntry of Icons.iconMap) {
                        if (cliEntry.keys.some(k => cliApps.includes(k) && t.includes(k)))
                            return cliEntry.icon
                    }
                }
                return entry.icon
            }
        }

        for (const entry of Icons.iconMap) {
            if (entry.keys.some(k => t.includes(k))) return entry.icon
        }

        return ""
    }

    QtObject {
        id: hyCache
        property var wsMap: ({})
        property bool pending: false

        function rebuild() {
            const m = {}
            const list = Hyprland.toplevels?.values ?? []
            for (const tl of list) {
                const id = tl?.workspace?.id
                if (!id) continue
                if (!m[id]) m[id] = []
                m[id].push(tl)
            }
            wsMap = m
        }

        function scheduleRebuild() {
            if (pending) return
            pending = true
            Qt.callLater(() => { pending = false; rebuild() })
        }

        Component.onCompleted: rebuild()
    }

    Timer { interval: 500; running: true; repeat: false; onTriggered: hyCache.rebuild() }
    Timer { interval: 2000; running: true; repeat: false; onTriggered: hyCache.rebuild() }

    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (!ev?.name) return
            if (["openwindow", "closewindow", "movewindowv2", "urgent", "activewindowv2", "windowtitlev2"].includes(ev.name)) {
                Hyprland.refreshToplevels()
                hyCache.scheduleRebuild()
            }
        }
    }
}
