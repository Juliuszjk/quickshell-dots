import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../../../theme.js" as Theme
import "../../../utils"
import ".."

// ResultDelegate — single row in the Spotlight results list.
// Handles all result types: app, emoji, clipboard, window, process, calc,
// translate, ssh, power, web, divider.

Item {
    id: delegateRoot
    width:  ListView.view.width
    height: model.type === "divider"        ? 16
          : model.type === "translate_dict" ? mainText.implicitHeight + 32
          : 52

    // ── STATE ─────────────────────────────────────────────────────────────────
    property int  selectedIndex: 0
    property bool isSelected:    index === selectedIndex

    // A Claude conversation has buttons and a title edited in place
    property int  pickedAction: -1      // picked button of the selected row, -1 = the row itself
    property bool editing:      false
    readonly property bool hasActions: isSelected && !editing && model.type === "claude" && model.action.includes("\n")
    readonly property bool highlighted: isSelected && pickedAction < 0
    readonly property Item editor:     editorLoader.item

    signal clickedItem(int idx)
    signal hoveredItem(int idx)
    signal actionHovered(int button)
    signal actionTriggered(int button)
    signal editAccepted()
    signal editCancelled()

    // ── HELPERS ───────────────────────────────────────────────────────────────
    // Types that use Nerd Font for their icon
    readonly property var nerdFontTypes: ["clip_text", "window", "power", "tool", "web", "process", "ssh", "cmd", "help", "claude",
                                          "calc", "translate", "translate_dict"]

    // Window glyphs may come from the own app-icon font (Svc.Hypr.getIcon)
    function getIconFont(type, glyph) {
        if (type === "window" || type === "claude") return Icons.fontFor(glyph)
        return nerdFontTypes.includes(type) ? Theme.iconFont : Theme.textFont
    }

    function getIconSize(type) {
        if (["clip_text", "calc", "translate", "translate_dict"].includes(type)) return 20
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

    Rectangle {
        anchors { fill: parent; rightMargin: rowActions.visible ? rowActions.width + 6 : 0 }
        radius: Theme.radiusInner
        color:  (isSelected && model.type !== "divider") ? Theme.hoverSpotlight : "transparent"
    }

    // ── CONTENT ROW ───────────────────────────────────────────────────────────
    RowLayout {
        visible: model.type !== "divider"
        anchors { fill: parent; margins: 12; rightMargin: rowActions.visible ? rowActions.width + 18 : 12 }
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
                visible:        ["emoji", "emoji_tone"].includes(model.type) || nerdFontTypes.includes(model.type)
            }
        }

        // Main label
        Label {
            id:               mainText
            text:             model.name
            opacity:          delegateRoot.editing ? 0 : 1
            font.family:      Theme.textFont
            font.pixelSize:   16
            font.weight:      (highlighted && model.type !== "translate_dict") ? 800 : 500
            color:            highlighted ? Theme.accent : Theme.fgMain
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
            visible:          highlighted && !delegateRoot.editing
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
        enabled:      model.type !== "divider" && !delegateRoot.editing
        onEntered:    delegateRoot.hoveredItem(index)
        onClicked:    delegateRoot.clickedItem(index)
    }

    // ── ROW BUTTONS ───────────────────────────────────────────────────────────
    RowActions {
        id: rowActions
        anchors { top: parent.top; bottom: parent.bottom; right: parent.right }
        visible: delegateRoot.hasActions
        actions: delegateRoot.hasActions ? [
            { icon: model.pinned ? "󰐄" : "󰐃", label: model.pinned ? "Unpin" : "Pin" },
            { icon: "󰏫", label: "Rename" }
        ] : []
        picked:  delegateRoot.pickedAction
        onHovered:   (button) => delegateRoot.actionHovered(button)
        onTriggered: (button) => delegateRoot.actionTriggered(button)
    }

    // ── TITLE EDITOR ──────────────────────────────────────────────────────────
    Loader {
        id: editorLoader
        active: delegateRoot.editing
        anchors { fill: parent; leftMargin: 42; rightMargin: 8; topMargin: 6; bottomMargin: 6 }

        sourceComponent: Rectangle {
            property alias text: titleInput.text

            color:        Theme.bgItem
            radius:       Theme.radiusInner
            border.width: 1
            border.color: Theme.accent

            TextInput {
                id: titleInput
                anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                text:              model.name
                color:             Theme.fgMain
                selectionColor:    Qt.alpha(Theme.accent, 0.35)
                selectedTextColor: Theme.fgMain
                font.family:       Theme.textFont
                font.pixelSize:    16
                verticalAlignment: TextInput.AlignVCenter
                selectByMouse:     true
                clip:              true

                Keys.onReturnPressed: delegateRoot.editAccepted()
                Keys.onEnterPressed:  delegateRoot.editAccepted()
                Keys.onEscapePressed: delegateRoot.editCancelled()
                Component.onCompleted: { forceActiveFocus(); selectAll() }
            }
        }
    }
}
