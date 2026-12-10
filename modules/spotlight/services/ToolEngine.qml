import QtQuick

// ToolEngine — tools for Spotlight: OCR of a screen region, the colour picker,
// sending a file to the phone, the T7 backup, reloading the shell and web apps.
// `action` names a script in scripts/, or `term:<command>` (runs in a floating
// kitty, for scripts with output or prompts) or `webapp:<url>`; Actions runs it
// after Spotlight hides, so the region / colour selection isn't covered.
Item {
    id: root

    // ── CONFIG ────────────────────────────────────────────────────────────────
    readonly property var commands: [
        { name: "OCR: copy text from screen", iconText: "󰊄", action: "ocr-grab",
          keywords: ["ocr", "text", "scan", "copy text", "tesseract"] },
        { name: "Colour picker",              iconText: "󰈊", action: "picker",
          keywords: ["color", "colour", "picker", "pick", "eyedropper", "hex"] },
        { name: "Send file to phone",         iconText: "󰄜", action: "share-to-phone",
          keywords: ["send", "share", "phone", "file", "kde connect", "kdeconnect"] },
        { name: "Back up to T7",              iconText: "󰁯", action: "term:t7-backup",
          keywords: ["t7", "backup", "restic", "shield"] },
        { name: "Browse T7 backup",           iconText: "󰥨", action: "term:t7-browse",
          keywords: ["t7", "browse", "backup", "snapshot", "shield"] },
        { name: "Reload Quickshell",          iconText: "󰑓", action: "qs-theme-reload",
          keywords: ["reload", "quickshell", "qs"] },
        // Content opens the web app mode for it (WebAppEngine)
        { name: "Launch web app",             iconText: "󰖟", action: "webapp:",
          keywords: ["web", "webapp"] }
    ]

    // ── SEARCH ────────────────────────────────────────────────────────────────
    // isExplicit = true:  dedicated /x mode — show all on empty query
    // isExplicit = false: global mode — require 2+ chars to reduce noise, and 3+
    //                     before a keyword's start counts: Tools sit above Apps, so
    //                     "th" + Enter must not reload the shell instead of Thunar
    function search(query, limit, isExplicit = false) {
        const q = query.trim().toLowerCase()
        if (!isExplicit && q.length < 2) return []
        return root.commands
            .filter(cmd => (isExplicit && q === "")
                        || cmd.name.toLowerCase().includes(q)
                        || cmd.keywords.some(k => (k.startsWith(q) && (isExplicit || q.length >= 3)) || q.startsWith(k)))
            .slice(0, limit)
            .map(cmd => ({ name: cmd.name, iconText: cmd.iconText, action: cmd.action, type: "tool" }))
    }
}
