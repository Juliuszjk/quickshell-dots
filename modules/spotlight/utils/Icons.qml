import QtQuick

// Mode icon map for the Spotlight search field.
Item {
    id: root

    required property var commands

    function forMode(m) {
        switch (m) {
        case "calc":                 return "󰪚"
        case "web":
        case commands.cmdWeb:        return "󰖟"
        case commands.cmdWeather:    return "󰖐"
        case commands.cmdDef:        return ""
        case commands.cmdWin:        return "󰖲"
        case commands.cmdTrans:      return "󰊿"
        case commands.cmdPower:      return "󰐥"
        case commands.cmdSsh:        return "󰣀"
        case commands.cmdEmoji:      return "󰱨"
        case commands.cmdApp:        return "󰀲"
        case commands.cmdClip:       return "󰅍"
        case commands.cmdKill:       return "󰒓"
        case commands.cmdHelp:       return "󰋖"
        default:                     return ""
        }
    }
}
