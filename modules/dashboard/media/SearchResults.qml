import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme

// SearchResults — the Media tab's search: filter chips (All, Tracks, Artists,
// Albums, Playlists; Tab cycles them), then tracks as rows and the rest as
// cards. A track plays on click; an artist, album or playlist opens. Older
// results stay dimmed while the next query runs. A pasted playlist link shows
// that playlist with a Pin button instead (Spotify-made playlists can't be
// found any other way).

ColumnLayout {
    id: root

    readonly property var lib: Svc.SpotifyLibrary
    readonly property var res: lib.results
    readonly property var filters: ["All", "Tracks", "Artists", "Albums", "Playlists"]
    property int filter: 0

    readonly property int cardW:   84
    readonly property int cardGap: 12

    signal openRequested(var item)    // { kind: "playlist" | "album" | "artist", id, uri, name, … }
    signal pinRequested()
    signal trackMenuRequested(var track, point scenePos)   // { uri, index: -1 }

    function nextFilter() { root.filter = (root.filter + 1) % root.filters.length }

    // Cards share one shape: { kind, uri, name, sub, image, item }
    function cards(kind) {
        const src = kind === "artist" ? root.res.artists : kind === "album" ? root.res.albums : root.res.playlists
        return (src ?? []).map(a => ({
            kind:  kind,
            uri:   a.uri,
            name:  a.name,
            sub:   kind === "artist" ? "Artist" : kind === "album" ? "Album · " + a.sub : "Playlist",
            image: a.image,
            item:  a
        }))
    }
    // "All" mixes the top artist, albums and playlists into one row
    readonly property var mixed: {
        const ar = cards("artist"), al = cards("album"), pl = cards("playlist")
        const fit = Math.max(1, Math.floor((width + cardGap) / (cardW + cardGap)))
        return ar.slice(0, 1).concat(al.slice(0, 3), pl.slice(0, 2), ar.slice(1), al.slice(3), pl.slice(2)).slice(0, fit)
    }
    readonly property bool empty: (res.tracks ?? []).length + (res.artists ?? []).length
                                  + (res.albums ?? []).length + (res.playlists ?? []).length === 0

    function activate(c) {
        root.openRequested(Object.assign({}, c.item, { kind: c.kind }))
    }

    readonly property bool pinning: lib.pinId !== ""
    readonly property bool pinned:  pinning && lib.playlists.some(p => p.id === lib.pinId)

    spacing: Theme.gapCard

    // ── PIN A PASTED PLAYLIST ─────────────────────────────────────────────────
    Item {
        Layout.fillWidth:  true
        Layout.fillHeight: true
        visible: root.pinning

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 12

            CoverArt {
                Layout.alignment:       Qt.AlignHCenter
                Layout.preferredWidth:  120
                Layout.preferredHeight: 120
                visible: root.lib.pinCandidate !== null
                source:  root.lib.pinCandidate?.image ?? ""
                glyph:   "󰲸"
            }
            StatusNote {
                Layout.alignment: Qt.AlignHCenter
                glyph:  root.lib.pinCandidate ? "" : "󰐃"
                title:  root.lib.pinState === "loading" ? "Looking up the playlist…"
                      : root.lib.pinState === "error" ? "Couldn't find this playlist"
                      : root.lib.pinCandidate?.name ?? ""
                detail: root.lib.pinState === "error" ? "Check the link; it has to be a public playlist."
                      : root.lib.pinCandidate === null ? ""
                      : root.pinned ? "Already in your playlists"
                      : "Pinned playlists stay in your grid. Its songs show once it has played here."
                action: root.lib.pinCandidate === null ? ""
                      : root.pinned ? "Open"
                      : root.lib.pinState === "pinning" ? "Pinning…" : "Pin playlist"
                onActionClicked: root.pinRequested()
            }
        }
    }

    // ── FILTERS ───────────────────────────────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        visible: !root.pinning
        spacing: 8

        Repeater {
            model: root.filters

            Rectangle {
                id: chip
                required property string modelData
                required property int    index
                readonly property bool   on: index === root.filter

                implicitWidth:  chipLabel.implicitWidth + 24
                implicitHeight: 28
                radius:       height / 2
                color:        chip.on ? Theme.accent : chipMouse.containsMouse ? Theme.subtleFillHover : "transparent"
                border.width: 1
                border.color: chip.on ? Theme.accent : Theme.outline
                Behavior on color { ColorAnimation { duration: 120 } }

                Text {
                    id: chipLabel
                    anchors.centerIn: parent
                    text:           chip.modelData
                    font.family:    Theme.textFont
                    font.pixelSize: 12
                    font.weight:    chip.on ? 600 : 500
                    color:          chip.on ? Theme.fgOnAccent : Theme.fgMuted
                }
                MouseArea {
                    id: chipMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape:  Qt.PointingHandCursor
                    onClicked:    root.filter = chip.index
                }
            }
        }

        Item { Layout.fillWidth: true }

        Text {
            text:           "Enter plays · Tab switches filter"
            font.family:    Theme.textFont
            font.pixelSize: 12
            color:          Theme.fgMuted
        }
    }

    // ── RESULTS ───────────────────────────────────────────────────────────────
    Item {
        Layout.fillWidth:  true
        Layout.fillHeight: true
        visible: !root.pinning

        StatusNote {
            anchors.centerIn: parent
            visible: root.empty || root.lib.searchError !== ""
            glyph:   "󰍉"
            title:   root.lib.searchError === "noauth" ? "Sign in to Spotify"
                   : root.lib.searchError !== "" ? "Search failed"
                   : root.lib.searching ? "Searching…" : "No results for “" + root.lib.query.trim() + "”"
            detail:  root.lib.searchError === "noauth" ? "Search needs a one-time sign-in in the browser."
                   : root.lib.searchError
            action:  root.lib.searchError === "noauth" ? (Svc.SpotifyLike.loggingIn ? "Waiting for the browser…" : "Sign in") : ""
            onActionClicked: Svc.SpotifyLike.login()
        }

        Flickable {
            id: flick
            anchors.fill: parent
            visible:       !root.empty && root.lib.searchError === ""
            clip:          true
            contentHeight: content.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            opacity: root.lib.searching ? 0.5 : 1
            Behavior on opacity { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }

            // Back to the top for a new filter or query
            Connections {
                target: root
                function onFilterChanged() { flick.contentY = 0 }
                function onResChanged()    { flick.contentY = 0 }
            }

            ColumnLayout {
                id: content
                width:   flick.width
                spacing: Theme.gapCard

                // Tracks
                Caption {
                    visible: (root.filter === 0 || root.filter === 1) && (root.res.tracks ?? []).length > 0
                    text:    "Tracks"
                }
                Column {
                    Layout.fillWidth: true
                    visible: root.filter === 0 || root.filter === 1
                    Repeater {
                        model: (root.res.tracks ?? []).slice(0, root.filter === 0 ? 4 : undefined)
                        TrackRow {
                            required property var modelData
                            width:     parent.width
                            uri:       modelData.uri
                            name:      modelData.name
                            artists:   modelData.artists
                            album:     modelData.album
                            duration:  modelData.duration
                            image:     modelData.image
                            onClicked: root.lib.play(uri, false)
                            onMenuRequested: p => root.trackMenuRequested({ uri: uri, index: -1 }, p)
                        }
                    }
                }

                // Artists, albums, playlists
                Caption {
                    visible: root.filter !== 1 && cardFlow.count > 0
                    text:    ["Artists · Albums · Playlists", "", "Artists", "Albums", "Playlists"][root.filter]
                }
                Flow {
                    Layout.fillWidth: true
                    visible: root.filter !== 1
                    spacing: root.cardGap

                    Repeater {
                        id: cardFlow
                        model: root.filter === 0 ? root.mixed
                             : root.filter === 2 ? root.cards("artist")
                             : root.filter === 3 ? root.cards("album")
                             : root.filter === 4 ? root.cards("playlist") : []

                        ResultCard {
                            required property var modelData
                            width: root.cardW
                            name:  modelData.name
                            sub:   modelData.sub
                            image: modelData.image
                            round: modelData.kind === "artist"
                            glyph: modelData.kind === "artist" ? "󰀄" : modelData.kind === "album" ? "󰀥" : "󰲸"
                            onClicked: root.activate(modelData)
                        }
                    }
                }
            }
        }
    }
}
