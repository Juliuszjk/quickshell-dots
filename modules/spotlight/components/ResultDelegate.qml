import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../../theme.js" as Theme
import "../../../utils"

// ResultDelegate — single row in the Spotlight results list.
// Handles all result types: app, emoji, clipboard, window, process, calc,
// translate, ssh, power, web, divider.

Rectangle {
    id: delegateRoot
    width:  ListView.view.width
    height: model.type === "divider"        ? 16
          : model.type === "translate_dict" ? mainText.implicitHeight + 32
          : 52
    radius: Theme.radiusInner
    color:  (isSelected && model.type !== "divider") ? Theme.hoverSpotlight : "transparent"


    // ── STATE ─────────────────────────────────────────────────────────────────
    property int  selectedIndex: 0
    property bool isSelected:    index === selectedIndex

    signal clickedItem(int idx)
    signal hoveredItem(int idx)

    // ── HELPERS ───────────────────────────────────────────────────────────────
    // Types that use Nerd Font for their icon
    readonly property var nerdFontTypes: ["clip_text", "window", "power", "tool", "web", "process", "ssh", "cmd", "help", "claude"]

    // Window glyphs may come from the own app-icon font (Svc.Hypr.getIcon)
    function getIconFont(type, glyph) {
        if (type === "window" || type === "claude") return Icons.fontFor(glyph)
        return nerdFontTypes.includes(type) ? Theme.iconFont : Theme.textFont
    }

    function getIconSize(type) {
        if (type === "clip_text") return 20
        return nerdFontTypes.includes(type) ? 22 : 26
    }

    function getSubtitle(type, desc, workspace) {
        if (type === "window") return "Workspace " + workspace
        return ({
            "process":        desc,
            "ssh":            desc,
            "claude":         desc,
            "cmd":            desc,
            "help":           desc,
            "calc":           "Result",
            "translate":      "Translation",
            "translate_dict": "Dictionary",
            "emoji_tone":     "Tone",
            "emoji":          "Emoji",
            "clip_text":      "Clipboard",
            "clip_image":     "Clipboard",
            "power":          "System",
            "tool":           "Tool",
            "web":            desc !== "" ? desc : "Web Search",
            "app":            "App"
        })[type] || "App"
    }

    // ── CONTENT ROW ───────────────────────────────────────────────────────────
    RowLayout {
        visible: model.type !== "divider"
        anchors { fill: parent; margins: 12 }
        spacing: 16

        // Icon area
        Item {
            width:  24
            height: 24
            Layout.alignment: Qt.AlignTop

            // App / clipboard image icon.
            // App icons: the desktop entry's Icon= value.
            //   Absolute paths  → "file://<path>"
            //   XDG theme names → resolved via Quickshell.iconPath with check, so a
            //   name missing from the theme yields "" (the glyph fallback) instead of
            //   the icon provider's magenta checkerboard
            // Clipboard images: absolute PNG paths from cache dir → "file://<path>"
            Image {
                id:           iconImage
                anchors.fill: parent
                visible:      (model.type === "app" || model.type === "clip_image") && status === Image.Ready
                source:       (model.type === "app" || model.type === "clip_image") && model.iconSource !== ""
                                  ? (model.iconSource.startsWith("/") ? "file://" + model.iconSource : Quickshell.iconPath(model.iconSource, true))
                                  : ""
                sourceSize:   Qt.size(48, 48)
                asynchronous: true
                // PreserveAspectFit for app icons (square, must not be cropped)
                // PreserveAspectCrop for clipboard image thumbnails
                fillMode:     model.type === "clip_image" ? Image.PreserveAspectCrop : Image.PreserveAspectFit
            }

            // Fallback glyph when app image failed to load
            Label {
                anchors.centerIn: parent
                text:           "󰀲"
                font.family:    Theme.iconFont
                font.pixelSize: 22
                color:          isSelected ? Theme.accent : Theme.fgMuted
                visible:        model.type === "app" && iconImage.status !== Image.Ready
            }

            // Nerd Font / emoji glyph
            Label {
                anchors.centerIn: parent
                text:           model.iconText || ""
                font.pixelSize: getIconSize(model.type)
                font.family:    getIconFont(model.type, model.iconText)
                color:          isSelected ? Theme.accent : Theme.fgMuted
                visible:        ["emoji", "emoji_tone", "clip_text", "window", "power", "tool",
                                 "web", "process", "ssh", "cmd", "help", "claude"].includes(model.type)
            }

            // Calc icon
            Label {
                anchors.centerIn: parent
                text:           "󰪚"
                font.family:    Theme.iconFont
                font.pixelSize: 20
                color:          isSelected ? Theme.accent : Theme.fgMuted
                visible:        model.type === "calc"
            }

            // Translate icon
            Label {
                anchors.centerIn: parent
                text:           "󰊿"
                font.family:    Theme.iconFont
                font.pixelSize: 20
                color:          isSelected ? Theme.accent : Theme.fgMuted
                visible:        model.type === "translate" || model.type === "translate_dict"
            }
        }

        // Main label
        Label {
            id:               mainText
            text:             model.name
            font.family:      Theme.textFont
            font.pixelSize:   16
            font.weight:      (isSelected && model.type !== "translate_dict") ? 800 : 500
            color:            isSelected ? Theme.accent : Theme.fgMain
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            maximumLineCount: model.type === "translate_dict" ? 100 : 1
            wrapMode:         model.type === "translate_dict" ? Text.WordWrap : Text.NoWrap
            elide:            Text.ElideRight
        }

        // Subtitle (type badge / workspace / desc) — visible only when selected
        Label {
            text:             getSubtitle(model.type, model.desc, model.workspace)
            font.family:      Theme.textFont
            font.pixelSize:   12
            color:            Theme.fgMuted
            visible:          isSelected
            Layout.alignment: Qt.AlignTop
        }
    }

    // ── DIVIDER ───────────────────────────────────────────────────────────────
    Rectangle {
        visible:          model.type === "divider"
        anchors.centerIn: parent
        width:   parent.width - 24
        height:  1
        color:   Theme.border
        opacity: 0.6
    }

    // ── MOUSE ─────────────────────────────────────────────────────────────────
    MouseArea {
        anchors.fill: parent
        hoverEnabled: model.type !== "divider"
        enabled:      model.type !== "divider"
        onEntered:    delegateRoot.hoveredItem(index)
        onClicked:    delegateRoot.clickedItem(index)
    }
}
