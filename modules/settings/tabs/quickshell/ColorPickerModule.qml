import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../../../../theme.js" as Theme

// ColorPickerModule — pick one of the colour schemes matugen offers for the
// current wallpaper and apply it.

ColumnLayout {
    id: colorPickerRoot
    Layout.alignment: Qt.AlignHCenter
    spacing: 24

    // ── TUNABLES ──────────────────────────────────────────────────────────────
    readonly property string cacheColorsFile: Quickshell.env("HOME") + "/.cache/quickshell/wppicker-colors.json"
    readonly property string colorsTmpFile:   (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/wppicker-colors.json"

    // ── STATE ─────────────────────────────────────────────────────────────────
    property var  previewColors:    []
    property var  palettes:         []
    property int  selectedColorIdx: 0
    property bool applying:         false

    function applyColor() {
        if (previewColors.length !== 4) return
        colorPickerRoot.applying = true
        const wallpaper = Quickshell.env("HOME") + "/.config/hypr/current_wallpaper"
        const cmd = `matugen image '${wallpaper}' --mode dark --source-color-index ${colorPickerRoot.selectedColorIdx}`
        Quickshell.execDetached(["bash", "-c", cmd])
        applyTimer.start()
    }

    // ── CONNECTIONS ───────────────────────────────────────────────────────────
    Process {
        id: colorProc
        running: false
        onExited: colorsFile.reload()
    }

    FileView {
        id:           colorsFile
        path:         colorPickerRoot.cacheColorsFile
        preload:      false
        watchChanges: false
        onTextChanged: {
            try {
                const raw = JSON.parse(text().trim())
                if (raw && Array.isArray(raw.sources) && raw.sources.length === 4) {
                    colorPickerRoot.previewColors = raw.sources
                    colorPickerRoot.palettes      = raw.palettes || []
                    return
                } else if (Array.isArray(raw) && raw.length === 4) {
                    colorPickerRoot.previewColors = raw
                    colorPickerRoot.palettes      = []
                    return
                }
            } catch (_) {}
            tmpColorsFile.reload()
        }
    }

    FileView {
        id:           tmpColorsFile
        path:         colorPickerRoot.colorsTmpFile
        preload:      false
        printErrors:  false   // the file only exists after the wallpaper picker ran
        watchChanges: false
        onTextChanged: {
            try {
                const raw = JSON.parse(text().trim())
                if (raw && Array.isArray(raw.sources) && raw.sources.length === 4) {
                    colorPickerRoot.previewColors = raw.sources
                    colorPickerRoot.palettes      = raw.palettes || []
                } else if (Array.isArray(raw) && raw.length === 4) {
                    colorPickerRoot.previewColors = raw
                    colorPickerRoot.palettes      = []
                }
            } catch (_) {}
        }
    }

    Component.onCompleted: colorsFile.reload()

    Timer {
        id:       applyTimer
        interval: 1200
        onTriggered: colorPickerRoot.applying = false
    }

    // ── UI ────────────────────────────────────────────────────────────────────
    RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 24

        // ── LEFT: 4 SOURCE SWATCHES VERTICAL ──────────────────────────────────
        ColumnLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: 8

            Repeater {
                model: colorPickerRoot.previewColors

                Item {
                    required property var modelData
                    required property int index

                    readonly property bool selected: colorPickerRoot.selectedColorIdx === index

                    width: 52
                    height: 52

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.selected ? 52 : 44
                        height: parent.selected ? 52 : 44
                        radius: parent.selected ? 14 : 12
                        color: parent.modelData
                        antialiasing: true

                        Behavior on width  { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on radius { NumberAnimation { duration: 180 } }

                        // Selection ring
                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            color: "transparent"
                            border.color: parent.parent.selected ? Theme.fgMain : Qt.alpha(Theme.fgMain, 0.2)
                            border.width: parent.parent.selected ? 2 : 1
                            antialiasing: true
                            Behavior on border.color { ColorAnimation { duration: 180 } }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: colorPickerRoot.selectedColorIdx = index
                        }
                    }
                }
            }
        }

        // ── DIVIDER ───────────────────────────────────────────────────────────
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            width: 1
            height: 206
            color: Qt.alpha(Theme.fgMain, 0.1)
            visible: colorPickerRoot.palettes.length === 4
        }

        // ── RIGHT: PALETTE TILES VERTICAL ─────────────────────────────────────
        Item {
            id: strip
            Layout.alignment: Qt.AlignVCenter
            visible: colorPickerRoot.palettes.length === 4
            width: 160
            height: 206

            readonly property var pal: colorPickerRoot.palettes.length > colorPickerRoot.selectedColorIdx
                ? colorPickerRoot.palettes[colorPickerRoot.selectedColorIdx] : null

            property color pAccent:     pal ? pal.accent     : Theme.accent
            property color pAccentBlue: pal ? pal.accentBlue : Theme.accentBlue
            property color pAccentRed:  pal ? pal.accentRed  : Theme.accentRed
            property color pFgMain:     pal ? pal.fgMain     : Theme.fgMain
            property color pFgOnAccent: pal ? pal.fgOnAccent : Theme.fgOnAccent

            Behavior on pAccent     { ColorAnimation { duration: 260 } }
            Behavior on pAccentBlue { ColorAnimation { duration: 260 } }
            Behavior on pAccentRed  { ColorAnimation { duration: 260 } }
            Behavior on pFgMain     { ColorAnimation { duration: 260 } }
            Behavior on pFgOnAccent { ColorAnimation { duration: 260 } }

            readonly property var tiles: [
                { key: "accent",  color: strip.pAccent     },
                { key: "2nd",     color: strip.pAccentBlue },
                { key: "err",     color: strip.pAccentRed  },
                { key: "fg",      color: strip.pFgMain     },
                { key: "fg@acc",  color: strip.pFgOnAccent },
            ]

            ColumnLayout {
                anchors.fill: parent
                spacing: 4

                Repeater {
                    model: strip.tiles

                    Item {
                        required property var modelData
                        required property int index

                        Layout.fillWidth: true
                        height: 38

                        property bool hovered: false

                        Rectangle {
                            id: tileRect
                            anchors.centerIn: parent
                            width: parent.hovered ? strip.width : strip.width - 16
                            height: parent.hovered ? 38 : 24
                            radius: 10
                            color: parent.modelData.color
                            antialiasing: true

                            Behavior on width  { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            Behavior on color  { ColorAnimation  { duration: 260 } }

                            // Subtle border
                            Rectangle {
                                anchors.fill: parent
                                radius: parent.radius
                                color: "transparent"
                                border.color: Qt.alpha(Theme.fgMain, 0.1)
                                border.width: 1
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: parent.hovered = true
                            onExited:  parent.hovered = false
                        }
                    }
                }
            }
        }
    }

    // ── APPLY BUTTON BOTTOM ───────────────────────────────────────────────────
    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        visible: colorPickerRoot.previewColors.length === 4
        width: 237 // 52 (left) + 24 (spacing) + 1 (divider) + 24 (spacing) + 160 (right)
        height: 40
        radius: Theme.radiusInner
        color: colorPickerRoot.applying ? Theme.bgCard : Theme.accent
        Behavior on color { ColorAnimation { duration: 200 } }

        Text {
            anchors.centerIn: parent
            text: colorPickerRoot.applying ? "…" : "Apply"
            color: colorPickerRoot.applying ? Theme.fgMuted : Theme.fgOnAccent
            font.family: Theme.textFont
            font.pixelSize: 14
            font.bold: true
            Behavior on color { ColorAnimation { duration: 200 } }
        }

        MouseArea {
            anchors.fill: parent
            enabled: !colorPickerRoot.applying
            cursorShape: Qt.PointingHandCursor
            onClicked: colorPickerRoot.applyColor()
        }
    }
}
