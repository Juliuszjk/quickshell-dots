import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Services.Mpris

import "../../../components" as Lib
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../components/media" as MediaUi

// MediaCard — Spotify now-playing card (MPRIS via Svc.Media), kept for the upcoming Media tab.
//
// Shows album art over a blurred copy of it, title, artist, time, a seek bar and
// playback controls; colours come from the art (ArtPalette). Clicking the card
// focuses the Spotify window; Space toggles playback while the pointer is over the
// card (handled by the owner). Collapses when Spotify isn't running.

Rectangle {
    id: root

    signal closeRequested()

    // ── VISIBILITY / ANIMATION ────────────────────────────────────────────────
    // Card is always visible — collapses only if there is truly no player at all.
    property real animH: root.hasPlayer ? 120 : 0
    implicitHeight: animH
    Behavior on animH   { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }

    visible: animH > 1
    opacity: root.hasPlayer ? 1.0 : 0.0
    Behavior on opacity { NumberAnimation { duration: 170 } }

    radius: 24
    color:  Theme.bgCard
    clip:   true

    // Rounded clip mask — required because clip: true alone doesn't clip child images
    layer.enabled: root.visible
    layer.smooth:  true
    layer.effect: OpacityMask {
        maskSource: Rectangle { width: root.width; height: root.height; radius: root.radius }
    }

    // ── PLAYER ────────────────────────────────────────────────────────────────
    property MprisPlayer player: Svc.Media.spotify

    property bool hasPlayer: root.player !== null
    property bool active:    root.hasPlayer

    readonly property bool hovered: cardHover.hovered
    function togglePlaying() { playBtn.togglePlaying() }

    HoverHandler { id: cardHover }

    // ── METADATA ──────────────────────────────────────────────────────────────
    readonly property string title:  root.player?.trackTitle  || "Not Playing"
    readonly property string artist: root.player?.trackArtist || "System Audio"
    readonly property string artUrl: root.player?.trackArtUrl || ""
    property string lastGoodArtUrl:  ""

    // Use the last known art URL while a new one loads to avoid blank flicker
    property string effectiveArtUrl: (root.artUrl && root.artUrl.length > 0)
                                     ? root.artUrl
                                     : root.lastGoodArtUrl

    onArtUrlChanged: {
        if (root.artUrl?.length > 0) root.lastGoodArtUrl = root.artUrl
    }

    // ── TIME ──────────────────────────────────────────────────────────────────
    // Seconds, straight from MPRIS (the Media service refreshes the position)
    readonly property real lenSec:     root.player?.lengthSupported ? root.player.length : 0
    readonly property real displayPos: root.player ? Math.max(0, Math.min(root.lenSec || Infinity, root.player.position)) : 0

    // ── TIME FORMATTING ───────────────────────────────────────────────────────
    function fmt(s) {
        if (isNaN(s) || s < 0) return "0:00"
        const h  = Math.floor(s / 3600)
        const m  = Math.floor((s % 3600) / 60)
        const ss = Math.floor(s % 60)
        const secStr = (ss < 10 ? "0" : "") + ss
        return h > 0
               ? h + ":" + (m < 10 ? "0" : "") + m + ":" + secStr
               : m + ":" + secStr
    }

    function fmtLen() { return root.lenSec > 0.5 ? root.fmt(root.lenSec) : "--:--" }

    // ── PALETTE ───────────────────────────────────────────────────────────────
    MediaUi.ArtPalette {
        id:       artPalette
        artUrl:   root.effectiveArtUrl
        sampling: root.visible
    }

    // ── BACKGROUND ────────────────────────────────────────────────────────────
    Item {
        anchors.fill: parent

        // Source image (hidden — fed into FastBlur)
        Image {
            id: bgArt
            anchors.fill: parent
            source:      root.effectiveArtUrl
            fillMode:    Image.PreserveAspectCrop
            visible:     false
            cache:       true
            asynchronous: true
            sourceSize:  Qt.size(256, 256)
        }

        // Blurred art background
        FastBlur {
            anchors.fill: bgArt
            source:  bgArt
            radius:  80
            cached:  true
            visible: root.visible && root.effectiveArtUrl !== ""
        }

        // Dark scrim over art, or solid card colour when no art
        Rectangle {
            anchors.fill: parent
            color: root.effectiveArtUrl !== "" ? Qt.rgba(0, 0, 0, 0.65) : Theme.bgCard
        }

        // Subtle tint derived from album palette
        Rectangle { anchors.fill: parent; color: artPalette.bgTint }
    }

    // Clicking the card focuses or launches Spotify
    MouseArea {
        anchors.fill: parent
        cursorShape:  Qt.PointingHandCursor
        onClicked: {
            Quickshell.execDetached(["bash", "-lc", "pgrep -x spotify >/dev/null && hyprctl dispatch \"hl.dsp.focus({ window = 'class:Spotify' })\""])
            root.closeRequested()
        }
    }

    // ── CONTENT ───────────────────────────────────────────────────────────────
    RowLayout {
        anchors { fill: parent; margins: 10 }
        spacing: 8

        // Album art thumbnail
        Item {
            Layout.preferredWidth:  92
            Layout.preferredHeight: 92
            Layout.alignment: Qt.AlignVCenter

            Image {
                anchors.centerIn: parent
                width:  92
                height: 92
                source:      root.effectiveArtUrl
                fillMode:    Image.PreserveAspectCrop
                cache:       true
                asynchronous: true
                sourceSize:  Qt.size(128, 128)

                // Rounded clip
                layer.enabled: root.visible && root.effectiveArtUrl !== ""
                layer.smooth:  true
                layer.effect: OpacityMask {
                    maskSource: Rectangle {
                        width:  92
                        height: 92
                        radius: 12
                    }
                }
            }
        }

        // Track info + progress + controls
        ColumnLayout {
            Layout.fillWidth:  true
            Layout.fillHeight: true
            spacing: 0

            Item { Layout.fillHeight: true; Layout.minimumHeight: 0 }

            // Title / artist / time
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    text:           root.title
                    font.family:    Theme.textFont
                    font.pixelSize: 17
                    font.weight:    600
                    color:          artPalette.titleColor
                    elide:          Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text:           root.artist
                    font.family:    Theme.textFont
                    font.pixelSize: 15
                    font.weight:    500
                    color:          artPalette.artistColor
                    elide:          Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text:           root.fmt(root.displayPos) + " / " + root.fmtLen()
                    font.family:    Theme.textFont
                    font.pixelSize: 14
                    font.weight:    600
                    color:          artPalette.timeColor
                    Layout.topMargin: 2
                }
            }

            Item { Layout.fillHeight: true; Layout.minimumHeight: 0 }

            // Previous / wavy progress / next
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Lib.MediaButton {
                    icon: "󰒮"; size: 26; tint: artPalette.accentColor
                    onClicked: if (root.player?.canGoPrevious) root.player.previous()
                }
                MediaUi.SeekBar {
                    Layout.fillWidth:       true
                    Layout.leftMargin:      -10
                    Layout.rightMargin:     -10
                    Layout.preferredHeight: 20   // taller hit area for easier grab
                    player:   root.player
                    length:   root.lenSec
                    position: root.displayPos
                    playing:  playBtn.uiPlaying
                    color:    artPalette.accentColor
                }
                Lib.MediaButton {
                    icon: "󰒭"; size: 26; tint: artPalette.accentColor
                    onClicked: if (root.player?.canGoNext) root.player.next()
                }
            }

            Item { Layout.fillHeight: true; Layout.minimumHeight: 0 }
        }

        // Play / pause button
        MediaUi.PlayButton {
            id: playBtn
            Layout.preferredWidth:  42
            Layout.preferredHeight: 42
            Layout.alignment: Qt.AlignVCenter
            player:    root.player
            tint:      artPalette.accentColor
            iconColor: artPalette.titleColor
        }
    }
}
