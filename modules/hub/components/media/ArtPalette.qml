import QtQuick

// ArtPalette — colours for the MediaCard taken from the album art. A tiny hidden
// copy of the art is grabbed, a 6×6 grid of it is averaged, and the average is
// lifted toward white so text stays legible on the dark blurred background.
// Until art loads (or without art) the neutral defaults are used.

Item {
    id: root

    property string artUrl:  ""
    property bool   sampling: true  // sample only while the card is shown

    // ── OUTPUT ────────────────────────────────────────────────────────────────
    property color accentColor: Qt.rgba(0.85, 0.85, 0.85, 1)
    property color titleColor:  Qt.rgba(1, 1, 1, 0.95)
    property color artistColor: Qt.rgba(1, 1, 1, 0.65)
    property color timeColor:   Qt.rgba(1, 1, 1, 0.45)
    property color bgTint:      Qt.rgba(1, 1, 1, 0.06)

    x: -1000; y: -1000
    width:  32
    height: 32

    function mix(a, b, t) {
        return Qt.rgba(a.r + (b.r-a.r)*t, a.g + (b.g-a.g)*t, a.b + (b.b-a.b)*t, 1)
    }

    // Off-screen image used only for grabToImage() sampling
    Image {
        id: artSample
        anchors.fill: parent
        source:       root.artUrl
        sourceSize:   Qt.size(32, 32)
        fillMode:     Image.PreserveAspectCrop
        visible:      false
        opacity:      0.0
        cache:        true
        asynchronous: true

        onStatusChanged: {
            if (!root.sampling || !root.artUrl) return
            if (status !== Image.Ready || !root.Window.window) return

            artSample.grabToImage(function(res) {
                if (!res?.image?.pixelColor) return
                const img = res.image
                const w = img.width, h = img.height
                if (w <= 0 || h <= 0) return

                let r = 0, g = 0, b = 0, n = 0
                for (let yy = 0; yy < 6; yy++) {
                    for (let xx = 0; xx < 6; xx++) {
                        const c = img.pixelColor(
                            Math.floor((xx + 0.5) * w / 6),
                            Math.floor((yy + 0.5) * h / 6)
                        )
                        r += c.r; g += c.g; b += c.b; n++
                    }
                }
                if (n <= 0) return

                const avg    = Qt.rgba(r/n, g/n, b/n, 1)
                const lifted = root.mix(avg, Qt.rgba(1, 1, 1, 1), 0.55)

                root.accentColor = lifted
                root.titleColor  = root.mix(lifted, Qt.rgba(1, 1, 1, 1), 0.4)
                root.artistColor = Qt.rgba(lifted.r, lifted.g, lifted.b, 0.75)
                root.timeColor   = Qt.rgba(lifted.r, lifted.g, lifted.b, 0.55)
                root.bgTint      = Qt.rgba(avg.r, avg.g, avg.b, 0.08)
            })
        }
    }
}
