import QtQuick

// Carousel — horizontal wallpaper strip that keeps the selection centred and
// filters by the search query.

ListView {
    id: root

    property int  selectedIndex: 0
    property bool overlayVisible: false
    property bool blockMouse:     false
    property int  trueCount:      0

    signal itemActivated()
    signal selectionChanged(int index)

    width:       Math.min(parent.width, 1900)
    height:      600
    orientation: ListView.Horizontal
    spacing:     -50
    clip:        true
    model:       ListModel { id: resultsModel }
    currentIndex: selectedIndex

    opacity: overlayVisible ? 0.25 : 1.0
    Behavior on opacity { NumberAnimation { duration: 200 } }

    header: Item { width: Math.max(0, root.width / 2 - 800 / 2); height: 1 }
    footer: Item { width: Math.max(0, root.width / 2 - 800 / 2); height: 1 }

    highlightFollowsCurrentItem: true
    highlightMoveDuration:       380
    highlightMoveVelocity:       -1
    highlightRangeMode:          ListView.ApplyRange
    preferredHighlightBegin:     width / 2 - 800 / 2
    preferredHighlightEnd:       width / 2 + 800 / 2
    boundsBehavior:              Flickable.StopAtBounds
    cacheBuffer:                 1000

    displaced: Transition {
        NumberAnimation {
            properties: "x,y"
            duration:   380
            easing.type: Easing.OutQuart
        }
    }

    onSelectedIndexChanged: currentIndex = selectedIndex

    onWidthChanged: {
        if (width <= 0 || resultsModel.count === 0) return
        snapToSelection()
    }

    delegate: CarouselItem {
        required property string path
        required property string name

        isSelected:     index === root.selectedIndex
        selectedIndex:  root.selectedIndex
        overlayVisible: root.overlayVisible
        blockMouse:     root.blockMouse
        wallpaperPath:  path
        wallpaperName:  name
        onSelect:       idx => { root.selectionChanged(idx) }
        onActivate:     root.itemActivated()
    }

    Timer {
        id:          animRestoreTimer
        interval:    50
        onTriggered: root.highlightMoveDuration = 380
    }

    function snapToSelection() {
        if (width <= 0 || resultsModel.count === 0) return
        const prev = highlightMoveDuration
        highlightMoveDuration = 0
        positionViewAtIndex(selectedIndex, ListView.Center)
        highlightMoveDuration = prev > 0 ? prev : 380
    }

    function filterAll(matched, query) {
        const terms = query.trim().toLowerCase().split(/\s+/).filter(t => t.length > 0)

        root.trueCount = matched.length
        root.highlightMoveDuration = 0
        resultsModel.clear()
        if (root.trueCount === 0) return

        if (terms.length > 0) {
            root.selectedIndex = 0
            for (const wp of matched) resultsModel.append(wp)
            root.positionViewAtIndex(0, ListView.Center)
        } else {
            // matched is sorted newest-first — center on index 0 in the infinite loop
            let copies = Math.max(15, Math.ceil(600 / root.trueCount))
            if (copies % 2 === 0) copies++

            let huge = []
            for (let c = 0; c < copies; c++) huge = huge.concat(matched)

            const startIndex = Math.floor(copies / 2) * root.trueCount
            root.selectedIndex = startIndex
            for (const wp of huge) resultsModel.append(wp)
            root.positionViewAtIndex(startIndex, ListView.Center)
        }

        animRestoreTimer.restart()
    }

    function moveSelection(step, hasSearchQuery) {
        if (resultsModel.count === 0) return

        highlightMoveDuration = 380

        if (hasSearchQuery) {
            root.selectedIndex = (root.selectedIndex + step + resultsModel.count) % resultsModel.count
        } else {
            root.selectedIndex += step
        }
    }

    function selectedEntry() {
        if (resultsModel.count === 0) return null
        return resultsModel.get(root.selectedIndex)
    }

    function selectedName() {
        const entry = selectedEntry()
        return entry ? entry.name : ""
    }

    function selectedPath() {
        const entry = selectedEntry()
        return entry ? entry.path : ""
    }

    function hasResults() {
        return resultsModel.count > 0
    }
}
