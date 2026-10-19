import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import "../../../theme.js" as Theme

// LanguageBar — source/target language selector for translate and dictionary modes.
// Emits sourceChanged, targetChanged, or swapRequested when the user interacts.

RowLayout {
    id: root
    spacing: 16

    // ── STATE ─────────────────────────────────────────────────────────────────
    property string sourceLang: "auto"
    property string targetLang: "pl"

    signal sourceChanged(string code)
    signal targetChanged(string code)
    signal swapRequested()


    // ── LANGUAGE LISTS ────────────────────────────────────────────────────────
    readonly property var sourceLanguages: [
        { code: "auto", name: "Detect Language" },
        { code: "en",   name: "English"         },
        { code: "pl",   name: "Polish"          },
        { code: "de",   name: "German"          },
        { code: "es",   name: "Spanish"         }
    ]

    readonly property var targetLanguages: [
        { code: "en", name: "English" },
        { code: "pl", name: "Polish"  },
        { code: "de", name: "German"  },
        { code: "es", name: "Spanish" }
    ]

    // ── HELPERS ───────────────────────────────────────────────────────────────
    function getLangName(code) {
        const lang = sourceLanguages.find(l => l.code === code)
        return lang ? lang.name : code.toUpperCase()
    }

    // ── LANGUAGE BUTTON ───────────────────────────────────────────────────────
    component LangButton: Rectangle {
        id: btn

        property string currentCode: ""
        property var    langModel:   []
        property bool   isSource:    true

        Layout.fillWidth:      true
        Layout.preferredHeight: 48
        radius:       Theme.radiusInner
        color:        mouseArea.containsMouse ? Theme.bgItemHover : Theme.bgItem
        border.width: 1
        border.color: popupMenu.opened ? Theme.accent : "transparent"
        Behavior on color { ColorAnimation { duration: 100 } }

        Label {
            anchors.centerIn: parent
            text:        root.getLangName(btn.currentCode)
            font.family: Theme.textFont
            font.pixelSize: 15
            font.weight: 700
            color: (btn.isSource && btn.currentCode === "auto") ? Theme.fgMuted : Theme.accentBlue
        }

        MouseArea {
            id:           mouseArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape:  Qt.PointingHandCursor
            onClicked:    popupMenu.open()
        }

        Popup {
            id:      popupMenu
            y:       parent.height + 6
            width:   parent.width
            padding: 6

            background: Rectangle {
                color:        Theme.bgCard
                radius:       Theme.radiusInner
                border.width: 1
                border.color: Theme.border
                layer.enabled: true
                layer.effect: DropShadow {
                    radius:         24
                    samples:        32
                    color:          Qt.rgba(0, 0, 0, 0.5)
                    verticalOffset: 8
                }
            }

            contentItem: ColumnLayout {
                spacing: 6 - 2

                Repeater {
                    model: btn.langModel
                    delegate: Rectangle {
                        Layout.fillWidth:      true
                        Layout.preferredHeight: 36
                        radius: 8
                        color:  itemMouse.containsMouse ? Theme.bgItemHover : "transparent"

                        Label {
                            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                            text:           modelData.name
                            font.family:    Theme.textFont
                            font.pixelSize: 14
                            font.weight:    btn.currentCode === modelData.code ? 800 : 500
                            color:          btn.currentCode === modelData.code ? Theme.accent : Theme.fgMain
                        }

                        MouseArea {
                            id:           itemMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                popupMenu.close()
                                if (btn.isSource) root.sourceChanged(modelData.code)
                                else              root.targetChanged(modelData.code)
                            }
                        }
                    }
                }
            }
        }
    }

    // ── LAYOUT ────────────────────────────────────────────────────────────────
    LangButton { currentCode: root.sourceLang; langModel: root.sourceLanguages; isSource: true  }

    // Swap button
    Rectangle {
        width:  36
        height: 36
        radius: 18
        color:  "transparent"

        Label {
            anchors.centerIn: parent
            text:           "⇄"
            font.pixelSize: 22
            color:          Theme.fgMuted
        }
        MouseArea {
            anchors.fill: parent
            cursorShape:  Qt.PointingHandCursor
            onClicked:    root.swapRequested()
        }
    }

    LangButton { currentCode: root.targetLang; langModel: root.targetLanguages; isSource: false }
}
