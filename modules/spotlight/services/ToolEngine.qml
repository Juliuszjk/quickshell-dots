import QtQuick

// ToolEngine — screen and phone tools for Spotlight: OCR of a screen region,
// the colour picker and sending a file to the phone. `action` names a script in
// scripts/; Actions runs it after Spotlight hides, so the region / colour
// selection isn't covered.
Item {
    id: root

    // ── CONFIG ────────────────────────────────────────────────────────────────
    readonly property var commands: [
        { name: "OCR: copy text from screen", iconText: "󰊄", action: "ocr-grab",
          keywords: ["ocr", "text", "scan", "copy text", "tesseract"] },
        { name: "Colour picker",              iconText: "󰈊", action: "picker",
          keywords: ["color", "colour", "picker", "pick", "eyedropper", "hex"] },
        { name: "Send file to phone",         iconText: "󰄜", action: "share-to-phone",
          keywords: ["send", "share", "phone", "file", "kde connect", "kdeconnect"] }
    ]

    // ── SEARCH ────────────────────────────────────────────────────────────────
    // isExplicit = true:  dedicated /x mode — show all on empty query
    // isExplicit = false: global mode — require 2+ chars to reduce noise
    function search(query, limit, isExplicit = false) {
        const q = query.trim().toLowerCase()
        if (!isExplicit && q.length < 2) return []
        return root.commands
            .filter(cmd => (isExplicit && q === "")
                        || cmd.name.toLowerCase().includes(q)
                        || cmd.keywords.some(k => k.startsWith(q) || q.startsWith(k)))
            .slice(0, limit)
            .map(cmd => ({ name: cmd.name, iconText: cmd.iconText, action: cmd.action, type: "tool" }))
    }
}
