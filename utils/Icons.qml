pragma Singleton
import QtQuick

QtObject {
    readonly property var iconMap: [
    // AI & Local LLMs
    { keys: ["gemini"],                                              icon: "󰫣"  },
    { keys: ["claude"],                                              icon: ""  },
    { keys: ["chatgpt", "chatbox", "ollama"],                        icon: "󰚩"  },

    // Communication & Social
    { keys: ["discord", "vesktop"],                                  icon: ""  },
    { keys: ["messenger"],                                           icon: ""  },
    { keys: ["telegram", "org.telegram.desktop"],                    icon: ""  },
    { keys: ["whatsapp"],                                            icon: ""  },
    { keys: ["slack"],                                               icon: ""  },
    { keys: ["teams", "zoom", "skype"],                              icon: "󰞇"  },
    { keys: ["messages", "signal", "google messages"],               icon: "󰭹"  },
    { keys: ["instagram"],                                           icon: ""  },
    { keys: ["tiktok"],                                              icon: "󰎇"  },
    { keys: ["thunderbird", "mail", "userapp-thunderbird"],          icon: "󰇮"  },
    { keys: ["contacts", "google contacts"],                         icon: "󰛦"  },
    { keys: ["twitter", "x11"],                                      icon: ""  },

    // Terminal Apps
    { keys: ["yazi:"],                                               icon: ""  },
    { keys: ["btop", "systemmonitor", "usage", "disk usage"],        icon: "󰻠"  },
    { keys: ["- n", "nvim", "vim"],                                  icon: ""  },

    // Browsers
    { keys: ["vivaldi", "vivaldi-stable"],                           icon: ""  },
    { keys: ["chromium", "chrome", "thorium"],                       icon: ""  },
    { keys: ["firefox", "zen", "librewolf"],                         icon: "󰈹"  },
    { keys: ["brave"],                                               icon: ""  },
    { keys: ["edge"],                                                icon: "󰇩"  },

    // Terminals
    { keys: ["kitty"],                                               icon: "󰄛"  },
    { keys: ["alacritty", "foot", "terminal", "wezterm", "konsole"], icon: ""  },

    // Editors / IDEs / Dev
    { keys: ["cursor", "code", "codium"],                            icon: "󰨞"  },
    { keys: ["rider", "jetbrains", "idea", "webstorm", "clion"],     icon: ""  },
    { keys: ["cmake", "cmake-gui"],                                  icon: ""  },
    { keys: ["java", "jconsole", "jshell", "java-java-openjdk"],     icon: ""  },
    { keys: ["github"],                                              icon: ""  },
    { keys: ["docker", "portainer", "portainer.io"],                 icon: ""  },
    { keys: ["android-studio"],                                      icon: "󰀲"  },
    { keys: ["postman", "insomnia", "dbeaver"],                      icon: "󰆯"  },

    // File Managers & Sync
    { keys: ["qbittorrent"],                                         icon: "󰍇"  },
    { keys: ["nautilus", "thunar", "dolphin", "filebrowser"],        icon: ""  },
    { keys: ["dropbox"],                                             icon: "󰇣"  },
    { keys: ["nextcloud", "onedrive"],                               icon: "󰅧"  },

    // Media / Audio / Video
    { keys: ["spotify"],                                             icon: ""  },
    { keys: ["mpv", "vlc", "tv time"],                               icon: "󰿎"  },
    { keys: ["audacity"],                                            icon: "󰎆"  },
    { keys: ["obs", "obs-studio"],                                   icon: "󰑋"  },
    { keys: ["pavucontrol", "galaxybuds", "galaxybudsclient"],       icon: "󰕾"  },
    { keys: ["cameractrls", "qv4l2", "qvidcap"],                     icon: "󰄀"  },
    { keys: ["kdenlive", "handbrake"],                               icon: "󰕧"  },

    // Graphics / Creative
    { keys: ["pinta", "drawing", "gimp", "inkscape", "krita"],       icon: "󰏘"  },
    { keys: ["imv", "loupe", "eog", "photos"],                       icon: "󰋩"  },
    { keys: ["blender"],                                             icon: "󰂫"  },
    { keys: ["figma"],                                               icon: ""  },

    // Games & Gaming Platforms
    { keys: ["steam"],                                               icon: ""  },
    { keys: ["heroic", "lutris", "retroarch", "prismlauncher"],      icon: "󰺵"  },
    { keys: ["minecraft"],                                           icon: "󰍳"  },
    { keys: ["waydroid"],                                            icon: ""  },
    { keys: ["unity", "unityhub"],                                   icon: "󰚯"  },

    // Wine / Proton
    { keys: ["wine", "proton", "protontricks", "winetricks"],        icon: "󰡶"  },

    // Office / Docs
    { keys: ["libreoffice-writer", "writer"],                        icon: "󰈬"  },
    { keys: ["libreoffice-calc", "calc"],                            icon: "󰧷"  },
    { keys: ["libreoffice-impress", "impress"],                      icon: "󰈧"  },
    { keys: ["libreoffice"],                                         icon: "󰈙"  },
    { keys: ["notesnook", "obsidian", "notion", "noted"],            icon: "󰠮"  },
    { keys: ["zathura", "evince", "pdf"],                            icon: "󰈦"  },

    // System / Utilities / Settings
    { keys: ["cachyos", "kernelmanager", "scx"],                     icon: ""  },
    { keys: ["networkmanager", "nm-applet", "nm-connection", "wihotspot"], icon: "󰤨"  },
    { keys: ["blueman", "blueman-manager"],                          icon: ""  },
    { keys: ["octopi"],                                              icon: ""  },
    { keys: ["btrfs", "disk", "btrfs-assistant", "gparted"],         icon: "󰋊"  },
    { keys: ["qt5ct", "qt6ct", "nwg-look", "breeze", "kvantum", "theme", "fcitx", "settings"], icon: "󰒓"  },
    { keys: ["kdeconnect", "scrcpy", "localsend", "bvnc", "bssh"],   icon: "󰄜"  },
    { keys: ["faugus"],                                              icon: "󰻀"  },
    { keys: ["copyq"],                                               icon: "󰅍"  },
    { keys: ["rofi", "launcher"],                                    icon: "󰀻"  },
    { keys: ["wireshark", "packettracer", "ciscopackettracer"],      icon: "󰌘"  },
    { keys: ["nvidia", "nvidia-settings"],                           icon: "󰢮"  },
    { keys: ["solaar"],                                              icon: "󰍽"  },
    { keys: ["ventoy"],                                              icon: "󰟶"  },
    { keys: ["quickshell"],                                          icon: "󱗆"  },
    { keys: ["goverlay", "displays", "nwg-displays"],                icon: "󰹑"  },
    { keys: ["usos"],                                                icon: "󰑴"  },
    { keys: ["timeshift", "virtualbox", "virt-manager"],             icon: "󰒋"  },

    // Fallback
    { keys: ["env-usercreated", "usr-usercreated", "faugus-usercreated"], icon: "󰀻" }
    ]
}
