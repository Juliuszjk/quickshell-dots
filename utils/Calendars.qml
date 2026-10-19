pragma Singleton

import QtQuick
import Quickshell

// Calendars — which calendars events can be written to: account calendars (named
// by e-mail), minus holiday ones.

Singleton {
    readonly property var readOnlyPatterns: [
        "święt", "holiday", "holid", "uroczyst", "public"
    ]

    function writableFromEvents(events) {
        const cals = []
        for (const e of events) {
            if (!e.calendar) continue
            if (cals.includes(e.calendar)) continue
            const cal = e.calendar.toLowerCase()
            const isEmail = cal.includes("@")
            const isHoliday = readOnlyPatterns.some(function(p) { return cal.includes(p) })
            if (isEmail && !isHoliday) cals.push(e.calendar)
        }
        return cals
    }
}
