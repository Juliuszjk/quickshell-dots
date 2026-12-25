pragma Singleton

import QtQuick
import Quickshell

// Dates — date helpers shared by the calendar views ("yyyy-MM-dd" strings, month
// grid math, moving the selection).

Singleton {
    function todayStr() {
        const d = new Date()
        return d.getFullYear() + "-"
             + String(d.getMonth() + 1).padStart(2, "0") + "-"
             + String(d.getDate()).padStart(2, "0")
    }

    function monthLabel(d) {
        return Qt.locale("en_GB").toString(d, "MMMM yyyy")
    }

    function daysInMonth(d) {
        return new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate()
    }

    function firstWeekday(d) {
        return (new Date(d.getFullYear(), d.getMonth(), 1).getDay() + 6) % 7
    }

    function cellDate(year, month, day) {
        return year + "-"
             + String(month + 1).padStart(2, "0") + "-"
             + String(day).padStart(2, "0")
    }

    function parseDateStr(dateStr) {
        const p = (dateStr || todayStr()).split("-")
        const out = new Date(Number(p[0]), Number(p[1]) - 1, Number(p[2]))
        out.setHours(12, 0, 0, 0)
        return out
    }

    // Monday of the week holding dateStr, as "yyyy-MM-dd"
    function mondayOf(dateStr) {
        const d = parseDateStr(dateStr)
        d.setDate(d.getDate() - (d.getDay() + 6) % 7)
        return cellDate(d.getFullYear(), d.getMonth(), d.getDate())
    }

    // "08:30" → "8:30"
    function shortTime(hhmm) {
        return (hhmm || "").replace(/^0(\d)/, "$1")
    }

    // "HH:mm" → minutes after midnight
    function minutesOf(hhmm) {
        const p = (hhmm || "0:0").split(":")
        return Number(p[0]) * 60 + Number(p[1])
    }

    // 25 → "25 min", 90 → "1 h 30 min", 120 → "2 h"
    function durationLabel(minutes) {
        const m = Math.max(0, Math.round(minutes))
        if (m < 60) return m + " min"
        return Math.floor(m / 60) + " h" + (m % 60 ? " " + m % 60 + " min" : "")
    }

    // 5400 → "1 h 30 min", 90 → "1 min 30 s"
    function secondsLabel(s) {
        const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), x = s % 60
        const p = []
        if (h) p.push(h + " h")
        if (m) p.push(m + " min")
        if (x) p.push(x + " s")
        return p.join(" ") || "0 s"
    }

    // How long ago `date` was, seen from nowMs: "just now", "12 min ago", "2 h ago", "3 d ago"
    function agoLabel(date, nowMs) {
        if (!date) return ""
        const min = Math.floor(((nowMs || Date.now()) - date.getTime()) / 60000)
        if (min < 1)    return "just now"
        if (min < 60)   return min + " min ago"
        if (min < 1440) return Math.floor(min / 60) + " h ago"
        return Math.floor(min / 1440) + " d ago"
    }

    function moveDate(dateStr, deltaDays) {
        const next = parseDateStr(dateStr)
        next.setDate(next.getDate() + deltaDays)
        return {
            dateStr: cellDate(next.getFullYear(), next.getMonth(), next.getDate()),
            month:   new Date(next.getFullYear(), next.getMonth(), 1)
        }
    }
}
