pragma Singleton
import QtQuick
import Quickshell
import "../theme.js" as Theme
import "AppGlyphs.js" as AppGlyphs

// Icons — the one app → Nerd Font glyph map. Keys are matched as lowercase
// substrings of a window class, window title, notification app name or audio
// stream name; the first matching entry wins, so specific keys come first.
// Windows (bar workspaces, Spotlight /w) prefer the own app-icon font: silhouettes
// traced from the apps' real icons by scripts/gen-app-icons, mapped per key in
// AppGlyphs.js; keys without one keep their Nerd Font glyph.

Singleton {
    id: root

    // ── OWN APP-ICON FONT ─────────────────────────────────────────────────────
    FontLoader {
        id: appFontLoader
        source: Qt.resolvedUrl("../assets/app-icons/app-icons.otf")
    }

    // Own glyphs are handed out only once the font is loaded, so a missing font
    // degrades to the Nerd glyphs instead of empty boxes
    readonly property bool   appFontReady: appFontLoader.status === FontLoader.Ready
    readonly property string appFont:      appFontLoader.name

    // Family to draw `glyph` with: the own font for its codepoints (Supplementary
    // Private Use Area-B), the Nerd Font for everything else
    function fontFor(glyph) {
        return String(glyph || "").codePointAt(0) >= 0x100000 ? root.appFont : Theme.iconFont
    }

    // Keys from iconMap that name terminal programs; matched against a terminal
    // window's title so nvim/btop/yazi get their own icon instead of the terminal's
    readonly property var cliKeys: ["yazi:", "ranger", "btop", "htop", "- n", "nvim", "vim", "lazygit",
                                     "systemmonitor", "usage"]

    // Shown for a window that matches nothing, and for web apps with no own entry
    readonly property string fallback: "󰣆"
    readonly property string webApp:   "󰇧"

    // ── LOOKUP ────────────────────────────────────────────────────────────────
    // Glyph of the matched key: its own app icon when `own` and one exists
    function _glyph(entry, key, own) {
        return (own && root.appFontReady && AppGlyphs.glyphs[key]) || entry.icon
    }

    // Glyph for the first entry whose key occurs in `text`, or `fallback`.
    // `own` prefers the own app-icon font (draw it with fontFor()).
    function forApp(text, fallback, own) {
        const s = String(text || "").toLowerCase()
        if (s !== "") {
            for (const entry of root.iconMap) {
                const key = entry.keys.find(k => s.includes(k))
                if (key !== undefined) return root._glyph(entry, key, own)
            }
        }
        return fallback ?? ""
    }

    // Glyph for a terminal program named in a window title, or ""
    function forCli(title, own) {
        const t = String(title || "").toLowerCase()
        for (const entry of root.iconMap) {
            const key = entry.keys.find(k => root.cliKeys.includes(k) && t.includes(k))
            if (key !== undefined) return root._glyph(entry, key, own)
        }
        return ""
    }

    // ── MAP ───────────────────────────────────────────────────────────────────
    readonly property var iconMap: [
    // AI & Local LLMs
    { keys: ["gemini"],                                              icon: "󰫢"  },
    { keys: ["claude"],                                              icon: "󰛄"  },
    { keys: ["chatgpt", "chatbox", "ollama"],                        icon: "󰚩"  },

    // Communication & Social
    { keys: ["discord", "vesktop"],                                  icon: ""  },
    { keys: ["messenger"],                                           icon: "󰈎"  },
    { keys: ["telegram", "org.telegram.desktop"],                    icon: ""  },
    { keys: ["whatsapp", "zapzap"],                                  icon: ""  },
    { keys: ["slack"],                                               icon: ""  },
    { keys: ["teams", "zoom", "skype", "mumble", "teamspeak"],       icon: "󰞇"  },
    { keys: ["messages", "signal", "google messages"],               icon: "󰭹"  },
    { keys: ["instagram"],                                           icon: ""  },
    { keys: ["tiktok"],                                              icon: "󰎇"  },
    { keys: ["thunderbird", "mail", "userapp-thunderbird",
             "betterbird", "geary", "evolution"],                    icon: "󰇮"  },
    { keys: ["contacts", "google contacts"],                         icon: "󰛦"  },
    { keys: ["element", "fractal", "nheko"],                         icon: "󰊌"  },
    { keys: ["mastodon", "tuba"],                                    icon: "󰫑"  },
    { keys: ["twitter", "x11"],                                      icon: ""  },

    // Terminal Apps
    { keys: ["yazi:", "ranger"],                                     icon: ""  },
    { keys: ["btop", "systemmonitor", "usage", "disk usage",
             "htop", "system-monitor", "missioncenter", "nokyan"],   icon: "󰻠"  },
    { keys: ["- n", "nvim", "vim", "neovide"],                       icon: ""  },
    { keys: ["lazygit"],                                             icon: "󰊢"  },

    // Browsers
    { keys: ["vivaldi", "vivaldi-stable"],                           icon: ""  },
    { keys: ["chromium", "chrome", "thorium"],                       icon: ""  },
    { keys: ["zen"],                                                 icon: "󰺕"  },
    { keys: ["firefox", "librewolf", "floorp", "waterfox"],          icon: "󰈹"  },
    { keys: ["brave"],                                               icon: ""  },
    { keys: ["edge"],                                                icon: "󰇩"  },
    { keys: ["qutebrowser", "epiphany"],                             icon: "󰇧"  },

    // Terminals
    { keys: ["kitty"],                                               icon: "󰄛"  },
    { keys: ["alacritty", "foot", "terminal", "wezterm",
             "konsole", "ghostty", "tilix", "xterm"],                icon: ""  },

    // Editors / IDEs / Dev
    { keys: ["cursor", "code", "codium"],                            icon: "󰨞"  },
    { keys: ["sublime"],                                             icon: ""  },
    { keys: ["emacs"],                                               icon: ""  },
    { keys: ["gnome-text-editor", "texteditor", "kate", "kwrite",
             "gedit", "mousepad", "featherpad", "dev.zed"],          icon: "󱩼"  },
    { keys: ["android-studio", "jetbrains-studio"],                  icon: "󰀲"  },
    { keys: ["rider", "jetbrains", "idea", "webstorm", "clion",
             "pycharm", "goland", "datagrip", "phpstorm",
             "rustrover"],                                           icon: ""  },
    { keys: ["cmake", "cmake-gui"],                                  icon: ""  },
    { keys: ["java", "jconsole", "jshell", "java-java-openjdk"],     icon: "󰅶"  },
    // Before "github": Faugus' window class is io.github.Faugus.faugus-launcher
    { keys: ["faugus"],                                              icon: "󰻀"  },
    { keys: ["github"],                                              icon: ""  },
    { keys: ["docker", "portainer", "portainer.io"],                 icon: ""  },
    { keys: ["postman", "insomnia", "dbeaver"],                      icon: "󰆯"  },
    { keys: ["meld", "kompare", "diffuse"],                          icon: "󰢪"  },
    { keys: ["godot"],                                               icon: ""  },

    // File Managers & Sync
    { keys: ["qbittorrent", "webtorrent", "transmission",
             "deluge", "fragments"],                                 icon: "󰍇"  },
    { keys: ["nautilus", "thunar", "dolphin", "filebrowser",
             "nemo", "pcmanfm"],                                     icon: ""  },
    { keys: ["dropbox"],                                             icon: "󰇣"  },
    { keys: ["nextcloud", "onedrive"],                               icon: "󰅧"  },
    { keys: ["file-roller", "org.kde.ark", "peazip", "xarchiver",
             "engrampa"],                                            icon: "󰀼"  },

    // Media / Audio / Video
    { keys: ["spotify"],                                             icon: ""  },
    { keys: ["rhythmbox", "strawberry", "elisa", "amberol",
             "lollypop", "tidal", "deezer", "spotube", "cider"],     icon: "󰝚"  },
    { keys: ["youtube", "freetube"],                                 icon: "󰗃"  },
    { keys: ["twitch"],                                              icon: "󰕃"  },
    { keys: ["stremio", "jellyfin", "plexamp", "kodi", "netflix",
             "animepahe", "trakt"],                                  icon: "󰔂"  },
    { keys: ["mpv", "vlc", "tv time", "celluloid", "haruna",
             "totem"],                                               icon: "󰿎"  },
    { keys: ["audacity"],                                            icon: "󰎆"  },
    { keys: ["obsproject", "obs-studio"],                            icon: "󰑋"  },
    { keys: ["pavucontrol", "galaxybuds", "galaxybudsclient",
             "easyeffects"],                                         icon: "󰕾"  },
    { keys: ["cameractrls", "qv4l2", "qvidcap"],                     icon: "󰄀"  },
    { keys: ["kdenlive", "handbrake", "shotcut", "openshot",
             "davinci", "resolve", "pitivi"],                        icon: "󰕧"  },
    { keys: ["ardour", "lmms", "bitwig", "reaper"],                  icon: "󰙽"  },

    // Graphics / Creative
    { keys: ["pinta", "drawing", "gimp", "inkscape", "krita"],       icon: "󰏘"  },
    // Before "eog", which it contains
    { keys: ["geogebra"],                                            icon: "󰠱"  },
    { keys: ["imv", "loupe", "eog", "immich", "photos",
             "shotwell", "gwenview"],                                icon: "󰋩"  },
    { keys: ["darktable", "rawtherapee", "digikam"],                 icon: "󰄄"  },
    { keys: ["blender"],                                             icon: "󰂫"  },
    { keys: ["freecad", "kicad", "openscad"],                        icon: "󰆦"  },
    { keys: ["drawio", "artcraft"],                                  icon: "󰏘"  },
    { keys: ["figma"],                                               icon: ""  },

    // Games & Gaming Platforms
    { keys: ["heroic", "lutris", "retroarch", "prismlauncher",
             "steam_app", "gamescope", "bottles", "osu!", "hades",
             "slay the spire", "afk arena"],                         icon: "󰺵"  },
    { keys: ["steam"],                                               icon: ""  },
    { keys: ["minecraft"],                                           icon: "󰍳"  },
    { keys: ["waydroid"],                                            icon: ""  },
    { keys: ["unity", "unityhub"],                                   icon: "󰚯"  },

    // Before "proton", which it contains
    { keys: ["protonvpn", "mullvad", "tailscale", "wireguard"],      icon: "󰦝"  },

    // Wine / Proton
    { keys: ["wine", "proton", "protontricks", "winetricks",
             ".exe"],                                                icon: "󰡶"  },

    // Science / Math / Learning
    { keys: ["octave"],                                              icon: "󰿉"  },
    { keys: ["matlab"],                                              icon: "󰿉"  },
    { keys: ["jupyter"],                                             icon: "󰠮"  },
    { keys: ["rstudio"],                                             icon: ""  },
    { keys: ["spyder"],                                              icon: "󰌠"  },
    { keys: ["qalculate", "calculator", "kcalc"],                    icon: "󰃬"  },
    { keys: ["anki"],                                                icon: "󰘸"  },
    { keys: ["calibre", "foliate", "zotero"],                        icon: "󱉟"  },
    { keys: ["suwayomi", "mihon", "komikku"],                        icon: "󰗚"  },

    // Office / Docs
    { keys: ["libreoffice-writer", "writer"],                        icon: "󰈬"  },
    { keys: ["libreoffice-calc", "calc"],                            icon: "󰧷"  },
    { keys: ["libreoffice-impress", "impress"],                      icon: "󰈧"  },
    { keys: ["libreoffice"],                                         icon: "󰈙"  },
    { keys: ["notesnook", "obsidian", "notion", "noted"],            icon: "󰠮"  },
    { keys: ["zathura", "evince", "pdf", "okular",
             "org.gnome.papers", "sioyek", "xdvi"],                  icon: "󰈦"  },

    // System / Utilities / Settings
    { keys: ["cachyos", "kernelmanager", "scx"],                     icon: ""  },
    { keys: ["networkmanager", "nm-applet", "nm-connection",
             "wihotspot"],                                           icon: "󰤨"  },
    { keys: ["blueman", "blueman-manager"],                          icon: ""  },
    { keys: ["octopi"],                                              icon: ""  },
    { keys: ["pamac", "gnome-software", "plasma-discover",
             "warehouse"],                                           icon: "󰓜"  },
    { keys: ["btrfs", "disk", "btrfs-assistant", "gparted",
             "filelight", "baobab"],                                 icon: "󰋊"  },
    { keys: ["lstopo", "cpu-x", "hardinfo"],                         icon: "󰘚"  },
    // Before "settings" (nvidia-settings)
    { keys: ["nvidia", "nvidia-settings"],                           icon: "󰢮"  },
    { keys: ["qt5ct", "qt6ct", "nwg-look", "breeze", "kvantum",
             "theme", "fcitx", "settings"],                          icon: "󰒓"  },
    { keys: ["kdeconnect", "scrcpy", "localsend", "bvnc", "bssh"],   icon: "󰄜"  },
    { keys: ["remmina", "rustdesk", "anydesk", "moonlight",
             "parsec"],                                              icon: "󰟀"  },
    { keys: ["keepassxc", "bitwarden", "1password", "seahorse"],     icon: "󰌋"  },
    { keys: ["printer", "cups"],                                     icon: "󰐪"  },
    { keys: ["copyq"],                                               icon: "󰅍"  },
    { keys: ["rofi", "launcher"],                                    icon: "󰀻"  },
    { keys: ["wireshark", "packettracer", "ciscopackettracer"],      icon: "󰌘"  },
    { keys: ["solaar"],                                              icon: "󰍽"  },
    { keys: ["ventoy"],                                              icon: "󰟶"  },
    { keys: ["quickshell"],                                          icon: "󱗆"  },
    { keys: ["goverlay", "displays", "nwg-displays"],                icon: "󰹑"  },
    { keys: ["usos"],                                                icon: "󰑴"  },
    { keys: ["homepage", "homarr", "dashy"],                         icon: "󰕮"  },
    { keys: ["calendar"],                                            icon: "󰃭"  },
    { keys: ["gnome.maps"],                                          icon: "󰍍"  },
    { keys: ["timeshift", "virtualbox", "virt-manager",
             "gnome-boxes", "qemu", "vmware"],                       icon: "󰒋"  },
    { keys: ["linguist", "qdbusviewer", "designer", "assistant"],    icon: ""  },

    // Notification senders that are not apps
    { keys: ["screenshot", "swappy", "flameshot"],                   icon: "󰹑"  },
    { keys: ["battery", "upower"],                                   icon: "󰁹"  },
    { keys: ["bluetooth"],                                           icon: "󰂯"  },
    { keys: ["network"],                                             icon: "󰤨"  },

    // Fallback
    { keys: ["env-usercreated", "usr-usercreated",
             "faugus-usercreated"],                                  icon: "󰀻" }
    ]
}
