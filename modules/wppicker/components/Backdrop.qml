import QtQuick
import QtQuick.Effects

// Backdrop — the selected wallpaper over the whole screen, blurred and dimmed so
// the carousel stands out from it. It is drawn small, blurred there and scaled
// up, which keeps the blur cheap; a new wallpaper fades in over the old one.

Item {
    id: root

    property string source: ""    // thumbnail path

    // Render size of the blurred picture; the screen gets it scaled up
    readonly property int  renderW: 480
    readonly property real ratio:   width > 0 ? height / width : 0.625

    clip: true

    onSourceChanged: {
        fade.stop()
        // Swap only once the front is fully shown: while it still fades in, the
        // back one is the only picture on screen and must stay
        if (front.opacity >= 1) {
            const back = front === imgA ? imgB : imgA
            back.z  = 1
            front.z = 0
            front   = back
        }
        front.opacity = 0
        front.source  = source ? "file://" + source : ""
        if (front.status === Image.Ready) fade.start()
    }

    property Image front: imgA

    Item {
        id:      pic
        width:   root.renderW
        height:  Math.round(root.renderW * root.ratio)
        visible: false

        Image {
            id: imgA
            anchors.fill: parent
            fillMode:     Image.PreserveAspectCrop
            sourceSize:   Qt.size(pic.width, pic.height)
            asynchronous: true
            cache:        false
            onStatusChanged: if (status === Image.Ready && root.front === imgA) fade.start()
        }
        Image {
            id: imgB
            anchors.fill: parent
            fillMode:     Image.PreserveAspectCrop
            sourceSize:   Qt.size(pic.width, pic.height)
            asynchronous: true
            cache:        false
            opacity:      0
            onStatusChanged: if (status === Image.Ready && root.front === imgB) fade.start()
        }
    }

    NumberAnimation {
        id:          fade
        target:      root.front
        property:    "opacity"
        to:          1
        duration:    260
        easing.type: Easing.OutQuad
    }

    MultiEffect {
        source:             pic
        width:              pic.width
        height:             pic.height
        anchors.centerIn:   parent
        // A little past the edges: the blur fades out towards them
        scale:              root.width / pic.width * 1.08
        autoPaddingEnabled: false
        blurEnabled:        true
        blur:               1
        blurMax:            32
        saturation:         -0.1
    }

    // Dark enough for the panels and the cards' outline to read on any wallpaper
    Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.55) }
}
