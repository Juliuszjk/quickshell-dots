.pragma library

// Captions — live dictation text as StyledText for a Text item: the confirmed
// words in one colour, the still-changing (partial) ones in another, escaped.
// Shared by the bar's dictation card, the drag bubble and the caption window.

function esc(s) {
    return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
}

// Colours are QML colours (or their strings); "#aarrggbb" keeps their alpha
function rich(confirmed, partial, confirmedColor, partialColor) {
    const c = String(confirmed || "").trim(), p = String(partial || "").trim()
    let out = c ? '<font color="' + confirmedColor + '">' + esc(c) + '</font>' : ""
    if (p) out += (c ? " " : "") + '<font color="' + partialColor + '">' + esc(p) + '</font>'
    return out
}
