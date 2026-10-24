import QtQuick
import QtQuick.Controls
import QtQuick.Shapes
import Qt5Compat.GraphicalEffects
import "../../../../theme.js" as Theme

// CarouselItem — one wallpaper thumbnail with its name; reports hover (select)
// and click (activate).

Item {
    id: del

    required property int  index
    required property bool isSelected
    required property int  selectedIndex
    required property bool overlayVisible
    required property bool blockMouse

    property string wallpaperPath: ""
    property string wallpaperName: ""

    signal select(int index)
    signal activate()

    readonly property int dist: Math.abs(index - selectedIndex)

    z:      isSelected ? 10 : 1
    width:  isSelected ? 800 : 160
    height: listViewRef.height

    opacity: dist === 0 ? 1.00
           : dist === 1 ? 1.00
           : dist === 2 ? 0.95
           : dist === 3 ? 0.90
           : dist === 4 ? 0.75
           : dist === 5 ? 0.50
           : 0.0

    Behavior on width   { NumberAnimation { duration: 380; easing.type: Easing.OutQuart } }
    Behavior on opacity { NumberAnimation { duration: 380; easing.type: Easing.OutQuart } }

    readonly property var listViewRef: ListView.view

    Item {
        id: visual
        width:  del.isSelected ? 750 : 160
        height: parent.height
        anchors.centerIn: parent
        Behavior on width { NumberAnimation { duration: 380; easing.type: Easing.OutQuart } }

        Shape {
            id: maskShape
            anchors.fill: parent
            visible: false
            ShapePath {
                fillColor:   "black"
                strokeColor: "transparent"
                strokeWidth: 0
                startX: 60; startY: 0
                PathLine { x: visual.width;      y: 0             }
                PathLine { x: visual.width - 60; y: visual.height }
                PathLine { x: 0;                 y: visual.height }
                PathLine { x: 60;                y: 0             }
            }
        }

        Item {
            id: contentContainer
            anchors.fill: parent

            layer.enabled: true
            layer.effect: OpacityMask {
                maskSource: ShaderEffectSource {
                    sourceItem: maskShape
                    hideSource: true
                    live:       true
                }
            }

            Image {
                anchors.fill: parent
                source:       "file://" + del.wallpaperPath
                fillMode:     Image.PreserveAspectCrop
                asynchronous: true
                sourceSize:   Qt.size(800, 600)
            }

            Rectangle {
                anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
                height:  70
                color:   Qt.rgba(0, 0, 0, 0.7)
                opacity: del.isSelected ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 250 } }

                Label {
                    anchors.centerIn: parent
                    text:                del.wallpaperName
                    color:               "white"   // on the black scrim over the photo, in any theme
                    font.family:         Theme.textFont
                    font.pixelSize:      18
                    font.weight:         800
                    elide:               Text.ElideRight
                    width:               parent.width - 130
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }

        Shape {
            anchors.fill: parent
            opacity: del.isSelected ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 200 } }
            ShapePath {
                fillColor:   "transparent"
                strokeColor: Theme.accent
                strokeWidth: 6
                joinStyle:   ShapePath.MiterJoin
                startX: 60; startY: 0
                PathLine { x: visual.width;      y: 0             }
                PathLine { x: visual.width - 60; y: visual.height }
                PathLine { x: 0;                 y: visual.height }
                PathLine { x: 60;                y: 0             }
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: {
                if (!del.blockMouse && !del.overlayVisible)
                    del.select(del.index)
            }
            onClicked: { if (!del.overlayVisible) del.activate() }
        }
    }
}
