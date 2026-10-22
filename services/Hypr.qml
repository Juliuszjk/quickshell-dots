pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../utils"

// Hypr — active workspace and the per-workspace window map for the bar, plus the
// window → glyph rule (class, or the title for terminal apps and web apps;
// Icons.fallback when nothing matches).

Singleton {
    id: root

    property alias wsMap: hyCache.wsMap
    property alias hyCache: hyCache
    property int activeWsId: Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1

    function getIcon(cls, title) {
        const c = (cls || "").toLowerCase()
        // Chromium web apps (class chrome-<site>__-Default): the site, then the title
        const site = c.match(/^chrome-(.+)__/)
        if (site) return Icons.forApp(site[1]) || Icons.forApp(title, Icons.webApp)
        const byClass = Icons.forApp(c)
        if (byClass === "") return Icons.forApp(title, Icons.fallback)
        if (c.includes("kitty") || c.includes("alacritty") || c.includes("foot"))
            return Icons.forCli(title) || byClass
        return byClass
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
