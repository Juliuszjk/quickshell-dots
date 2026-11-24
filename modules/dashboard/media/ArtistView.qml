import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme

// ArtistView — an opened artist in the Media tab: breadcrumb back, the header
// (round picture, shuffle and play the artist), up to 10 popular tracks and
// their albums & singles as cards; a card opens that album. Spotify closed the
// artist top-tracks endpoint to apps like this one, so "Popular" is the
// search's ranking of the artist's own tracks.

ColumnLayout {
    id: root

    readonly property var lib:    Svc.SpotifyLibrary
    readonly property var artist: lib.artist
    readonly property var info:   lib.artistData
    property string from: "Your playlists"

    readonly property int cardW:   84
    readonly property int cardGap: 12

    signal backRequested()
    signal albumRequested(var album)

    spacing: Theme.gapCard

    Crumb {
        Layout.fillWidth: true
        from:    root.from
        current: root.artist?.name ?? ""
        onBackRequested: root.backRequested()
    }

    ViewHeader {
        Layout.fillWidth:   true
        Layout.leftMargin:  4
        Layout.rightMargin: 4
        name:  root.artist?.name ?? ""
        sub:   "Artist"
        image: root.info?.image || (root.artist?.image ?? "")
        glyph: "󰀄"
        round: true
        onPlayRequested: shuffle => root.lib.play(root.artist.uri, shuffle)
    }

    Item {
        Layout.fillWidth:  true
        Layout.fillHeight: true

        StatusNote {
            anchors.centerIn: parent
            visible: !root.info || !!root.info.error
            glyph:   "󰀄"
            title:   root.lib.artistLoading ? "Loading…"
                   : root.lib.artistError !== "" ? "Couldn't load this artist" : "Nothing found"
            detail:  root.lib.artistLoading ? "" : root.lib.artistError
            action:  root.lib.artistLoading ? "" : "Play"
            onActionClicked: root.lib.play(root.artist.uri, false)
        }

        Flickable {
            id: flick
            anchors.fill: parent
            visible:       !!root.info && !root.info.error
            clip:          true
            contentHeight: content.implicitHeight
            boundsBehavior: Flickable.StopAtBounds

            Connections {
                target: root
                function onArtistChanged() { flick.contentY = 0 }
            }

            ColumnLayout {
                id: content
                width:   flick.width
                spacing: Theme.gapCard

                Caption {
                    visible: (root.info?.tracks ?? []).length > 0
                    text:    "Popular"
                }
                Column {
                    Layout.fillWidth: true
                    Repeater {
                        model: root.info?.tracks ?? []
                        TrackRow {
                            required property var modelData
                            required property int index
                            width:      parent.width
                            number:     index + 1
                            uri:        modelData.uri
                            name:       modelData.name
                            artists:    modelData.artists
                            album:      modelData.album
                            duration:   modelData.duration
                            image:      modelData.image
                            albumWidth: 130
                            onClicked:  root.lib.play(uri, false)
                        }
                    }
                }

                Caption {
                    visible: (root.info?.albums ?? []).length > 0
                    text:    "Albums & singles"
                }
                Flow {
                    Layout.fillWidth:    true
                    Layout.bottomMargin: 4
                    spacing: root.cardGap

                    Repeater {
                        model: root.info?.albums ?? []
                        ResultCard {
                            required property var modelData
                            width: root.cardW
                            name:  modelData.name
                            sub:   modelData.sub
                            image: modelData.image
                            glyph: "󰀥"
                            onClicked: root.albumRequested(Object.assign({ kind: "album" }, modelData))
                        }
                    }
                }
            }
        }
    }
}
