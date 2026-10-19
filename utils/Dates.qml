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
        return d.toLocaleDateString("en-GB", { month: "long", year: "numeric" })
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

    function moveDate(dateStr, deltaDays) {
        const next = parseDateStr(dateStr)
        next.setDate(next.getDate() + deltaDays)
        return {
            dateStr: cellDate(next.getFullYear(), next.getMonth(), next.getDate()),
            month:   new Date(next.getFullYear(), next.getMonth(), 1)
        }
    }
}
