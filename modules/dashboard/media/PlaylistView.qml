import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme

// PlaylistView — an opened playlist or album in the Media tab: breadcrumb back,
// the header (cover, name, details, a filter field, shuffle and play) and its
// tracks. Clicking a track plays the list from it (right click: its menu). The
// next 100 tracks load when the list nears its end; while a filter
// is typed every page loads, so it searches the whole playlist. Playlists the
// Web API keeps closed (Spotify-made ones, ones you only follow) show the tracks
// captured from Soloist's queue the last time they played, or a note.

ColumnLayout {
    id: root

    readonly property var  lib:      Svc.SpotifyLibrary
    readonly property var  playlist: lib.playlist
    readonly property bool isAlbum:  playlist?.kind === "album"
    readonly property bool filtering: lib.filter !== ""
    readonly property bool playingHere: !!playlist && lib.contextUri === playlist.uri
    property string from: "Your playlists"   // where the breadcrumb goes back to

    signal backRequested()
    // { uri, index, context }: `index` in the opened list, so Play keeps the context
    signal trackMenuRequested(var track, point scenePos)

    // A new list starts unfiltered (an album's details arriving keep the filter)
    readonly property string openUri: playlist?.uri ?? ""
    onOpenUriChanged: filterField.text = ""
    // The same list opened again starts unfiltered too
    Connections {
        target: root.lib
        function onFilterChanged() { if (root.lib.filter === "") filterField.text = "" }
    }

    function dateStr(epoch) {
        return Qt.locale("en_GB").toString(new Date(epoch * 1000), "d MMM, HH:mm")
    }

    spacing: Theme.gapCard

    Crumb {
        Layout.fillWidth: true
        from:    root.from
        current: root.playlist?.name ?? ""
        onBackRequested: root.backRequested()
    }

    ViewHeader {
        Layout.fillWidth:   true
        Layout.leftMargin:  4
        Layout.rightMargin: 4
        name:  root.playlist?.name ?? ""
        sub:   root.playlist?.sub ?? ""
        image: root.playlist?.image ?? ""
        glyph: root.isAlbum ? "󰀥" : "󰲸"
        liked: root.playlist?.id === "liked"
        // Kept while a filter is typed: a capture clears the list before refilling
        // it, and a rebuilt field would lose the keyboard focus
        tool:  root.lib.tracks.count > 0 || filterField.text !== "" ? filterComp : null
        onPlayRequested: shuffle => root.lib.play(root.playlist.uri, shuffle)
    }

    // Kept alive outside the Loader so its text survives the header's reloads
    Component {
        id: filterComp
        FilterField {
            text: filterField.text
            onTextChanged: filterField.text = text
        }
    }
    QtObject {
        id: filterField
        property string text: ""
        onTextChanged: root.lib.setFilter(text)
    }

    // ── TRACKS ────────────────────────────────────────────────────────────────
    ListView {
        id: list
        Layout.fillWidth:  true
        Layout.fillHeight: true
        visible: count > 0 || root.filtering
        clip:    true
        model:   root.filtering ? root.lib.filtered : root.lib.tracks
        boundsBehavior: Flickable.StopAtBounds

        // Load the next page well before the end (a filter loads them all itself)
        function nearEnd() {
            if (!root.filtering && contentHeight - contentY - height < 600) root.lib.loadMore()
        }
        onContentYChanged: nearEnd()
        onCountChanged:    nearEnd()

        delegate: TrackRow {
            required property int index
            required property var model

            width:      ListView.view.width
            number:     model.n !== undefined ? model.n : index + 1
            uri:        model.uri
            name:       model.name
            artists:    model.artists
            album:      model.album
            duration:   model.duration
            image:      model.image
            albumWidth: root.isAlbum ? 0 : 130
            onClicked:  root.lib.playAt(number - 1)
            onMenuRequested: p => root.trackMenuRequested({ uri: uri, index: number - 1,
                                                            context: root.playlist?.uri ?? "" }, p)
        }

        footer: Item {
            width:  ListView.view.width
            height: footerText.text !== "" ? Theme.itemH : 0

            Text {
                id: footerText
                anchors.centerIn: parent
                width:               parent.width - 24
                horizontalAlignment: Text.AlignHCenter
                elide:               Text.ElideRight
                text: {
                    const lib = root.lib
                    // A failed page stops a filter's loading; scrolling or typing tries again
                    if (lib.tracksError === "noauth" && !lib.tracksLoading)
                        return "Couldn't load more songs · sign in to Spotify again"
                    if (lib.tracksError !== "" && !lib.tracksLoading)
                        return "Couldn't load more songs · " + lib.tracksError
                    if (root.filtering && !lib.allLoaded)
                        return "Searching all " + lib.total + " songs… " + lib.tracks.count + " loaded"
                    if (root.filtering && list.count === 0) return "No songs match “" + lib.filter + "”"
                    if (lib.tracksLoading) return "Loading tracks…"
                    if (lib.unavailable && root.playingHere) return "Read from the queue while it plays"
                    if (lib.unavailable && lib.cachedAt > 0)
                        return "Songs as of " + root.dateStr(lib.cachedAt) + " · updated whenever it plays"
                    return ""
                }
                font.family:    Theme.textFont
                font.pixelSize: 12
                color:          Theme.fgMuted
            }
        }
    }

    // Loading, or a closed playlist with nothing captured yet
    Item {
        Layout.fillWidth:  true
        Layout.fillHeight: true
        visible: !list.visible

        StatusNote {
            anchors.centerIn: parent
            readonly property bool closed: root.lib.unavailable && !root.lib.tracksLoading
            readonly property bool noauth: root.lib.tracksError === "noauth" && !root.lib.tracksLoading
            glyph:  root.isAlbum ? "󰀥" : "󰲸"
            title:  root.lib.tracksLoading ? "Loading tracks…"
                  : noauth ? "Sign in to Spotify"
                  : root.lib.tracksError !== "" ? "Couldn't load the tracks"
                  : closed && !root.isAlbum ? "Play it once to see its tracks"
                  : closed ? "Spotify doesn't share this album" : "No tracks"
            detail: root.lib.tracksLoading ? ""
                  : noauth ? "Its songs need a one-time sign-in in the browser."
                  : root.lib.tracksError !== "" ? root.lib.tracksError
                  : closed && !root.isAlbum ? "Spotify keeps this playlist from other apps, so its songs are read from the queue while it plays."
                  : ""
            action: noauth ? (Svc.SpotifyLike.loggingIn ? "Waiting for the browser…" : "Sign in") : closed ? "Play" : ""
            onActionClicked: noauth ? Svc.SpotifyLike.login() : root.lib.play(root.playlist.uri, false)
        }
    }
}
