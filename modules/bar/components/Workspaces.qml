import QtQuick
import "../../../theme.js" as Theme

// Workspaces
Item {
    id: wsRoot
    required property var win
    required property var barPalette
    required property var hyCache

    implicitWidth:  wsContainer.width
    implicitHeight: wsContainer.height

    Rectangle {
        id: wsContainer
        height: 34
        width:  wsRow.width + 22
        anchors.left:           parent.left
        anchors.verticalCenter: parent.verticalCenter
        radius: 17
        color:  barPalette.pillBg
        clip:   true

        property int hoveredId:   0
        property int pressedId:   0
        property var hoveredItem: hoveredId > 0 ? wsRepeater.itemAt(hoveredId - 1) : null
        property var pressedItem: pressedId > 0 ? wsRepeater.itemAt(pressedId - 1) : null

        Rectangle {
            id: activePill
            property bool ready: false
            property var targetItem: {
                const _dep = wsRepeater.count
                return wsRepeater.itemAt(win.activeWsId - 1)
            }
            x:      targetItem ? wsRow.x + targetItem.x : 0
            width:  targetItem ? targetItem.width : 0
            height: 22
            anchors.verticalCenter: parent.verticalCenter
            radius: 13
            color:  barPalette.activePill

            onTargetItemChanged: {
                if (!ready && targetItem) ready = true
            }

            Behavior on x     { enabled: activePill.ready; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            Behavior on width { enabled: activePill.ready; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        }

        Item {
            id: hoverPillLayer
            anchors.fill: parent
            visible: wsContainer.hoveredId > 0 && wsContainer.hoveredId !== win.activeWsId
            opacity: visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Rectangle {
                property var t: wsContainer.hoveredItem
                x:      t ? wsRow.x + t.x : 0
                width:  t ? t.width : 0
                height: 25
                anchors.verticalCenter: parent.verticalCenter
                radius: 13
                gradient: Gradient {
                    GradientStop { position: 0.0;  color: barPalette.hoverPillG0 }
                    GradientStop { position: 0.45; color: barPalette.hoverPillG1 }
                    GradientStop { position: 1.0;  color: barPalette.hoverPillG2 }
                }
                Behavior on x     { NumberAnimation { duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.10 } }
                Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.08 } }
            }
        }

        Item {
            id: pressPillLayer
            anchors.fill: parent
            visible: wsContainer.pressedId > 0
            opacity: visible ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
            Rectangle {
                property var t: wsContainer.pressedItem
                x:      t ? wsRow.x + t.x : 0
                width:  t ? t.width : 0
                height: 25
                anchors.verticalCenter: parent.verticalCenter
                radius: 13
                color:  Qt.rgba(barPalette.textPrimary.r, barPalette.textPrimary.g, barPalette.textPrimary.b, 1)
                opacity: 0.10
                Behavior on x     { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            }
        }

        Row {
            id: wsRow
            anchors.centerIn: parent
            spacing: 2

            Repeater {
                id: wsRepeater
                model: 10

                Item {
                    id: wsDelegate
                    property int  wsId:       index + 1
                    property bool isActive:   win.activeWsId === wsId
                    property var  wsWindows:  hyCache.wsMap[wsId] ?? []
                    property int  winCount:   wsWindows.length
                    property bool hasWindows: winCount > 0

                    width:  hasWindows ? (winCount * 22 + 12) : 26
                    height: 34

                    HoverHandler {
                        id: wsHover
                        onHoveredChanged: {
                            if (hovered) wsContainer.hoveredId = wsId
                            else if (wsContainer.hoveredId === wsId) wsContainer.hoveredId = 0
                        }
                    }

                    y:     wsPress.pressed ? 1 : ((!isActive && wsHover.hovered) ? -2 : 0)
                    scale: (wsPress.pressed ? 0.96 : 1.0) * ((!isActive && wsHover.hovered) ? 1.10 : 1.0)
                    Behavior on y     { NumberAnimation { duration: 180;    easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.08 } }

                    Text {
                        anchors.centerIn: parent
                        visible:        !wsDelegate.hasWindows
                        text:           "•"
                        font.family:    Theme.iconFont
                        font.pixelSize: 16
                        lineHeight:     0.8
                        verticalAlignment: Text.AlignVCenter
                        color: isActive ? Theme.bgItem : (wsHover.hovered ? Theme.fgMain : Theme.fgMuted)
                        Behavior on color { ColorAnimation { duration: 140 } }
                    }

                    Row {
                        anchors.centerIn: parent
                        spacing: 0
                        visible: wsDelegate.hasWindows

                        Repeater {
                            model: wsDelegate.wsWindows
                            Item {
                                width:  22
                                height: 22

                                property string safeClass: {
                                    const o = modelData?.lastIpcObject
                                    const c = o?.class ?? o?.initialClass ?? o?.initialTitle ?? modelData?.title ?? ""
                                    return String(c)
                                }
                                property string safeTitle: {
                                    const o = modelData?.lastIpcObject
                                    return String(o?.title ?? modelData?.title ?? "")
                                }

                                QtObject {
                                    id: flashColor
                                    property color val: Theme.fgMain
                                    SequentialAnimation on val {
                                        running: modelData.urgent; loops: Animation.Infinite
                                        ColorAnimation { to: Theme.accentRed; duration: 200 }
                                        ColorAnimation { to: Theme.fgMain;    duration: 200 }
                                    }
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text:           win.getIcon(parent.safeClass, parent.safeTitle)
                                    font.family:    Theme.iconFont
                                    font.pixelSize: 20
                                    lineHeight:     0.8
                                    verticalAlignment: Text.AlignVCenter
                                    font.hintingPreference: Font.PreferNoHinting
                                    layer.enabled: true; layer.smooth: true; layer.mipmap: true
                                    color: wsDelegate.isActive ? Theme.bgItem
                                          : (modelData.urgent  ? flashColor.val
                                          : (wsHover.hovered   ? Theme.fgMain : Theme.fgMuted))
                                    scale: (wsDelegate.isActive && wsHover.hovered) ? 1.25 : 1.0
                                    Behavior on color { enabled: !modelData.urgent; ColorAnimation { duration: 140 } }
                                    Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.5 } }
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: wsPress
                        anchors.fill: parent; hoverEnabled: true
                        onPressed:  wsContainer.pressedId = wsId
                        onReleased: if (wsContainer.pressedId === wsId) wsContainer.pressedId = 0
                        onCanceled: if (wsContainer.pressedId === wsId) wsContainer.pressedId = 0
                        onClicked: win.det(`hyprctl dispatch 'hl.dsp.focus({ workspace = ${wsId} })'`)
                    }
                }
            }
        }
    }
}
