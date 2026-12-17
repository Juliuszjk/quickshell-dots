import QtQuick
import QtQuick.Layouts
import "../../../services" as Svc
import "../../../theme.js" as Theme

// HomeView — the Media tab's home ("Spotify-style pills"), one vertical scroll:
// Recently played as a 2×3 block of wide pills (the playing one marked), Made
// for you (Spotify-made playlists you played or pinned) as a sideways shelf with
// ‹ › buttons, Your playlists (Liked Songs first) as a six-column grid, and a
// collapsed "Hidden (n)" bar that lists hidden playlists with Show again.
// Clicking opens a playlist, the hover play button plays it, a right click
// opens TileMenu (Play, Open, Hide / Show again).

Item {
    id: root

    readonly property var lib: Svc.SpotifyLibrary
    readonly property int gap:     12
    readonly property int columns: 6
    readonly property int shelfSize: 100

    readonly property var mixes:      root.lib.playlists.filter(p => p.spotify && !p.hidden)
    // Played albums, artists and other users' playlists show only in Recently played
    readonly property var own:        root.lib.playlists.filter(p => !p.spotify && !p.other && !p.kind && !p.hidden)
    readonly property var hiddenList: root.lib.playlists.filter(p => p.hidden && !p.kind)
    property bool hiddenOpen: false

    readonly property bool menuOpen: menu.shown
    function closeMenu() { menu.close() }

    signal openRequested(var playlist)

    onVisibleChanged: if (!visible) menu.close()
    onHiddenListChanged: if (root.hiddenList.length === 0) root.hiddenOpen = false

    function showMenu(entry, scenePos) {
        const p = root.mapFromItem(null, scenePos.x, scenePos.y)
        menu.popup(entry, p.x, p.y)
    }

    // Not configured, signed out, loading or failed
    StatusNote {
        readonly property var lib: Svc.SpotifyLibrary
        anchors.centerIn: parent
        visible: lib.playlists.length === 0
        glyph:  "󰓇"
        title:  !lib.configured ? "Spotify isn't set up"
              : lib.playlistsError === "noauth" ? "Sign in to Spotify"
              : lib.playlistsLoading ? "Loading playlists…"
              : lib.playlistsError !== "" ? "Couldn't load your playlists" : "No playlists yet"
        detail: !lib.configured ? "Add spotifyClientId to private/private.json."
              : lib.playlistsError === "noauth" ? "Your playlists and search need a one-time sign-in in the browser."
              : lib.playlistsLoading ? "" : lib.playlistsError
        action: !lib.configured || lib.playlistsLoading ? ""
              : lib.playlistsError === "noauth" ? (Svc.SpotifyLike.loggingIn ? "Waiting for the browser…" : "Sign in")
              : lib.playlistsError !== "" ? "Try again" : ""
        onActionClicked: lib.playlistsError === "noauth" ? Svc.SpotifyLike.login() : lib.loadPlaylists()
    }

    Flickable {
        id: flick
        anchors.fill: parent
        visible:       root.lib.playlists.length > 0
        clip:          true
        contentWidth:  width
        contentHeight: content.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        // Expanding Hidden scrolls down to it once the list has grown
        property bool reveal: false
        onContentHeightChanged: if (reveal) {
            reveal = false
            scrollAnim.to = Math.max(0, contentHeight - height)
            scrollAnim.restart()
        }
        NumberAnimation { id: scrollAnim; target: flick; property: "contentY"; duration: 250; easing.type: Easing.OutCubic }

        ColumnLayout {
            id: content
            width:   flick.width
            spacing: 14

            // ── RECENTLY PLAYED ───────────────────────────────────────────────
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.lib.recent.length > 0
                spacing: 8

                SectionHead { title: "Recently played" }

                GridLayout {
                    Layout.fillWidth: true
                    columns:       3
                    rowSpacing:    8
                    columnSpacing: 8

                    Repeater {
                        model: root.lib.recent
                        RecentPill {
                            required property var modelData
                            Layout.fillWidth:      true
                            Layout.preferredWidth: 1   // equal columns, whatever the names
                            entry: modelData
                            onClicked:       root.openRequested(modelData)
                            onMenuRequested: p => root.showMenu(modelData, p)
                        }
                    }
                }
            }

            // ── MADE FOR YOU ──────────────────────────────────────────────────
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                SectionHead {
                    title: "Made for you"
                    meta:  root.mixes.length > 0 ? root.mixes.length + (root.mixes.length === 1 ? " playlist" : " playlists") : ""

                    Row {
                        visible: shelf.contentWidth > shelf.width
                        spacing: 6

                        RoundButton {
                            size:     26
                            iconSize: 16
                            icon:     "󰅁"
                            opacity:  shelf.atXBeginning ? 0.4 : 1
                            onClicked: shelf.page(-1)
                        }
                        RoundButton {
                            size:     26
                            iconSize: 16
                            icon:     "󰅂"
                            opacity:  shelf.atXEnd ? 0.4 : 1
                            onClicked: shelf.page(1)
                        }
                    }
                }

                ListView {
                    id: shelf
                    Layout.fillWidth:       true
                    Layout.preferredHeight: root.shelfSize + 40
                    visible:     count > 0
                    orientation: ListView.Horizontal
                    spacing:     root.gap
                    clip:        true
                    model:       root.mixes
                    boundsBehavior: Flickable.StopAtBounds

                    // Moves by the tiles that fit, so the cut-off one comes in whole
                    function page(dir) {
                        const step = Math.max(1, Math.floor((width + spacing) / (root.shelfSize + spacing))) * (root.shelfSize + spacing)
                        shelfAnim.to = Math.max(0, Math.min(contentWidth - width, contentX + dir * step))
                        shelfAnim.restart()
                    }
                    NumberAnimation { id: shelfAnim; target: shelf; property: "contentX"; duration: 250; easing.type: Easing.OutCubic }

                    delegate: PlaylistTile {
                        required property var modelData
                        width: root.shelfSize
                        entry: modelData
                        onClicked:       root.openRequested(modelData)
                        onMenuRequested: p => root.showMenu(modelData, p)
                    }
                }

                // Nothing Spotify-made yet: how they get here
                Rectangle {
                    Layout.fillWidth:       true
                    Layout.preferredHeight: 120
                    visible:      root.mixes.length === 0
                    color:        "transparent"
                    radius:       Theme.radiusInner
                    border.width: 1
                    border.color: Theme.outline

                    RowLayout {
                        anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
                        spacing: 14

                        Text {
                            text:           "󰌷"
                            font.family:    Theme.iconFont
                            font.pixelSize: 30
                            color:          Theme.accent
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 3

                            Text {
                                Layout.fillWidth: true
                                text:           "No Spotify mixes here yet"
                                font.family:    Theme.textFont
                                font.pixelSize: 13
                                font.weight:    600
                                color:          Theme.fgMain
                            }
                            Text {
                                Layout.fillWidth: true
                                text:           "Daily Mixes, Discover Weekly and Release Radar show up once you play them, or paste a playlist link in search to add one."
                                wrapMode:       Text.WordWrap
                                font.family:    Theme.textFont
                                font.pixelSize: 12
                                color:          Theme.fgMuted
                            }
                        }
                    }
                }
            }

            // ── YOUR PLAYLISTS ────────────────────────────────────────────────
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.own.length > 0
                spacing: 8

                SectionHead {
                    title: "Your playlists"
                    meta:  root.own.length + (root.own.length === 1 ? " playlist" : " playlists")
                }

                Grid {
                    id: grid
                    readonly property real cell: Math.floor((width - (root.columns - 1) * root.gap) / root.columns)
                    Layout.fillWidth: true
                    columns: root.columns
                    spacing: root.gap

                    Repeater {
                        model: root.own
                        PlaylistTile {
                            required property var modelData
                            width: grid.cell
                            entry: modelData
                            onClicked:       root.openRequested(modelData)
                            onMenuRequested: p => root.showMenu(modelData, p)
                        }
                    }
                }
            }

            // ── HIDDEN ────────────────────────────────────────────────────────
            ColumnLayout {
                Layout.fillWidth: true
                visible: root.hiddenList.length > 0
                spacing: 4

                Rectangle {
                    Layout.fillWidth:       true
                    Layout.preferredHeight: Theme.itemH
                    radius:       Theme.radiusInner
                    color:        hiddenMouse.containsMouse ? Theme.subtleFill : "transparent"
                    border.width: 1
                    border.color: Theme.outline
                    Behavior on color { ColorAnimation { duration: 120 } }

                    RowLayout {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        spacing: 10

                        Text {
                            text:           "󰈉"
                            font.family:    Theme.iconFont
                            font.pixelSize: 16
                            color:          Theme.fgMuted
                        }
                        Text {
                            Layout.fillWidth: true
                            text:           "Hidden (" + root.hiddenList.length + ")"
                            font.family:    Theme.textFont
                            font.pixelSize: 13
                            font.weight:    600
                            color:          Theme.fgMuted
                        }
                        Text {
                            visible:        !root.hiddenOpen
                            text:           "right-click a playlist → Hide"
                            font.family:    Theme.textFont
                            font.pixelSize: 12
                            color:          Theme.fgMuted
                        }
                        Text {
                            text:           root.hiddenOpen ? "󰅃" : "󰅀"
                            font.family:    Theme.iconFont
                            font.pixelSize: 18
                            color:          Theme.fgMuted
                        }
                    }
                    MouseArea {
                        id: hiddenMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape:  Qt.PointingHandCursor
                        onClicked: {
                            root.hiddenOpen = !root.hiddenOpen
                            flick.reveal = root.hiddenOpen
                        }
                    }
                }

                Repeater {
                    model: root.hiddenOpen ? root.hiddenList : []

                    delegate: Rectangle {
                        id: hrow
                        required property var modelData
                        Layout.fillWidth:       true
                        Layout.preferredHeight: Theme.itemH
                        radius: Theme.radiusInner
                        color:  hrowMouse.containsMouse ? Theme.subtleFillHover : "transparent"
                        Behavior on color { ColorAnimation { duration: 120 } }

                        MouseArea {
                            id: hrowMouse
                            anchors.fill:    parent
                            hoverEnabled:    true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape:     Qt.PointingHandCursor
                            onClicked: (m) => {
                                if (m.button === Qt.RightButton) root.showMenu(hrow.modelData, mapToItem(null, m.x, m.y))
                                else root.openRequested(hrow.modelData)
                            }
                        }

                        RowLayout {
                            anchors { fill: parent; leftMargin: 10; rightMargin: 8 }
                            spacing: 10

                            CoverArt {
                                Layout.preferredWidth:  30
                                Layout.preferredHeight: 30
                                source:  hrow.modelData.image ?? ""
                                glyph:   "󰲸"
                                opacity: 0.5
                            }
                            Text {
                                Layout.fillWidth: true
                                text:           hrow.modelData.name ?? ""
                                elide:          Text.ElideRight
                                font.family:    Theme.textFont
                                font.pixelSize: 13
                                color:          Theme.fgMuted
                            }
                            Text {
                                Layout.preferredWidth: 120
                                text:           hrow.modelData.sub ?? ""
                                elide:          Text.ElideRight
                                font.family:    Theme.textFont
                                font.pixelSize: 12
                                color:          Theme.fgMuted
                            }
                            Rectangle {
                                implicitWidth:  showRow.implicitWidth + 24
                                implicitHeight: 28
                                radius:       height / 2
                                color:        showMouse.containsMouse ? Theme.accent : "transparent"
                                border.width: 1
                                border.color: showMouse.containsMouse ? Theme.accent : Theme.outline
                                Behavior on color { ColorAnimation { duration: 120 } }

                                Row {
                                    id: showRow
                                    anchors.centerIn: parent
                                    spacing: 6

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text:           "󰈈"
                                        font.family:    Theme.iconFont
                                        font.pixelSize: 14
                                        color:          showMouse.containsMouse ? Theme.fgOnAccent : Theme.fgMain
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text:           "Show again"
                                        font.family:    Theme.textFont
                                        font.pixelSize: 12
                                        font.weight:    600
                                        color:          showMouse.containsMouse ? Theme.fgOnAccent : Theme.fgMain
                                    }
                                }
                                MouseArea {
                                    id: showMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape:  Qt.PointingHandCursor
                                    onClicked:    root.lib.unhide(hrow.modelData.id)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── CONTEXT MENU ──────────────────────────────────────────────────────────
    // Any click or scroll outside the open menu closes it
    MouseArea {
        anchors.fill:    parent
        visible:         menu.shown
        z:               9
        acceptedButtons: Qt.AllButtons
        onPressed: menu.close()
        onWheel:   menu.close()
    }

    TileMenu {
        id: menu
        bounds: root
        onPicked: (action, entry) => {
            if (action === "play")         root.lib.play(entry.uri, false)
            else if (action === "open")    root.openRequested(entry)
            else if (action === "hide")    root.lib.hide(entry.id)
            else if (action === "unhide")  root.lib.unhide(entry.id)
        }
    }
}
