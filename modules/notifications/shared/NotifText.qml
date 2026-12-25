import QtQuick
import "../../../theme.js" as Theme

// NotifText — a popup's text column: app name and "now", title, body.

Column {
    id: root

    required property var notif   // the popup row: app, summary, body, tint

    spacing: 3

    Row {
        spacing: 6
        Text {
            text:               root.notif.app.toUpperCase()
            font.family:        Theme.textFont
            font.pixelSize:     10
            font.weight:        700
            font.letterSpacing: 0.6
            color:              root.notif.tint
        }
        Text {
            text:           "now"
            font.family:    Theme.textFont
            font.pixelSize: 10
            color:          Qt.alpha(Theme.fgMain, 0.5)
        }
    }
    Text {
        width:            parent.width
        text:             root.notif.summary
        textFormat:       Text.PlainText
        font.family:      Theme.textFont
        font.pixelSize:   13
        font.weight:      700
        color:            Theme.fgMain
        wrapMode:         Text.Wrap
        elide:            Text.ElideRight
        maximumLineCount: 2
    }
    Text {
        width:            parent.width
        visible:          root.notif.body !== ""
        text:             root.notif.body
        textFormat:       Text.PlainText
        font.family:      Theme.textFont
        font.pixelSize:   12
        color:            Qt.alpha(Theme.fgMain, 0.62)
        wrapMode:         Text.Wrap
        elide:            Text.ElideRight
        maximumLineCount: 2
    }
}
