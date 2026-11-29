import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Wayland
import "../../theme.js" as Theme
import "../../services" as Svc
import "../../utils"
import "../../components" as Lib

// LockSurface — one monitor's lock screen (mockup "With tiles"): the frozen
// screen blurred, a big clock and date, the avatar, name and password field
// with Caps Lock and error chips; music and weather tiles bottom-left, what
// came in while away and battery / CPU / RAM bottom-right; suspend, restart
// and shut down at the bottom (the last two ask for the password). Locking
// blurs the sharp frame (which looks like the desktop) and slides the UI in;
// unlocking does the reverse, so the hand-over to the real desktop is seamless.

WlSessionLockSurface {
    id: root

    required property var lockRoot

    color: "black"

    readonly property bool out: lockRoot.unlocking
    property bool shown: false
    Component.onCompleted: shown = true

    // CPU / RAM for the tile while locked
    Binding { target: Svc.SystemStats; property: "running"; value: true }
    Component.onDestruction: Svc.SystemStats.running = false

    // ── BACKGROUND ────────────────────────────────────────────────────────────
    Item {
        anchors.fill: parent

        // 1 while locked; 0 shows the frame sharp and undimmed, as the desktop was
        property real veil: root.shown && !root.out ? 1 : 0
        Behavior on veil { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }

        Image {
            id: frame
            anchors.fill: parent
            source:  root.lockRoot.framePath(root.screen)
            cache:   false
            visible: false
        }
        MultiEffect {
            anchors.fill: parent
            source:       frame
            blurEnabled:  true
            blur:         parent.veil
            blurMax:      64
            saturation:   -0.1 * parent.veil
            visible:      frame.status === Image.Ready
        }
        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, (frame.status === Image.Ready ? 0.3 : 0.6) * parent.veil) }
    }

    // ── CENTRE ────────────────────────────────────────────────────────────────
    ColumnLayout {
        id: centre
        anchors.horizontalCenter: parent.horizontalCenter
        // Centred, a little above the middle so the tiles below keep their room
        y: (parent.height - implicitHeight) / 2 - parent.height * 0.04 + (root.out ? -180 : (root.shown ? 0 : -60))
        opacity: root.shown && !root.out ? 1 : 0
        scale: root.out ? 0.94 : 1
        spacing: 0
        Behavior on y       { SpringAnimation { spring: 3.5; damping: 0.35; epsilon: 0.5 } }
        Behavior on opacity { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
        Behavior on scale   { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }

        Text {
            id: clock
            Layout.alignment: Qt.AlignHCenter
            font.family: Theme.textFont; font.pixelSize: 178; font.weight: 800
            font.letterSpacing: -6
            font.features: { "tnum": 1 }
            color: Theme.fgMain
        }
        Text {
            id: dateText
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 6
            font.family: Theme.textFont; font.pixelSize: 26; font.weight: 600
            color: Theme.accent
        }
        // Running / done timers and the stopwatch; a done alarm is dismissed here
        TimerPills {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 22
            visible: Svc.Timers.active || Svc.Timers.alarms.some(a => a.firing || a.snoozeUntil > 0)
            onInteracted: input.forceActiveFocus()
        }
        Timer {
            interval: 1000; running: true; repeat: true; triggeredOnStart: true
            onTriggered: {
                const n = new Date()
                clock.text    = Qt.formatTime(n, "hh:mm")
                dateText.text = Qt.locale("en_GB").toString(n, "dddd, d MMMM")
            }
        }

        // Avatar
        Item {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 64
            width: 118; height: 118

            Rectangle { anchors.fill: parent; anchors.margins: -9; radius: width / 2; color: Qt.alpha(Theme.accent, 0.15) }
            Rectangle { anchors.fill: parent; anchors.margins: -3; radius: width / 2; color: Theme.accent }
            Rectangle { id: avatarMask; anchors.fill: parent; radius: width / 2; visible: false }
            Image {
                anchors.fill: parent
                source: Svc.AvatarState.avatarUrl
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(240, 240)
                layer.enabled: true
                layer.effect: OpacityMask { maskSource: avatarMask }
            }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 18
            text: Svc.Private.profileName
            font.family: Theme.textFont; font.pixelSize: 22; font.weight: 800
            color: Theme.fgMain
        }

        // Password
        Rectangle {
            id: field
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 16
            Layout.preferredWidth: 410
            Layout.preferredHeight: 62
            radius: 31
            color: Qt.alpha(Theme.bgCard, 0.55)
            border.width: 1.5
            border.color: root.lockRoot.error !== "" ? Theme.accentRed
                        : input.text !== "" ? Qt.alpha(Theme.accent, 0.8) : Theme.border
            Behavior on border.color { ColorAnimation { duration: 180 } }

            transform: Translate { id: shakeX }
            SequentialAnimation {
                id: shake
                NumberAnimation { target: shakeX; property: "x"; to: -10; duration: 50 }
                NumberAnimation { target: shakeX; property: "x"; to: 10;  duration: 70 }
                NumberAnimation { target: shakeX; property: "x"; to: -8;  duration: 70 }
                NumberAnimation { target: shakeX; property: "x"; to: 6;   duration: 60 }
                NumberAnimation { target: shakeX; property: "x"; to: 0;   duration: 50 }
            }
            Connections {
                target: root.lockRoot
                function onFailuresChanged() { if (root.lockRoot.failures > 0) { shake.restart(); input.text = "" } }
            }

            TextInput {
                id: input
                anchors { fill: parent; leftMargin: 26; rightMargin: 66 }
                clip: true    // a long password scrolls left; keep the dots inside the field
                verticalAlignment: TextInput.AlignVCenter
                echoMode: TextInput.Password
                passwordCharacter: "•"
                font.family: Theme.textFont; font.pixelSize: 22; font.letterSpacing: 3
                color: Theme.fgMain
                selectionColor: Qt.alpha(Theme.accent, 0.4)
                focus: true
                enabled: !root.lockRoot.checking
                onAccepted: root.lockRoot.submit(text)
                onTextChanged: if (text !== "") root.lockRoot.error = ""
                Keys.onEscapePressed: { text = ""; root.lockRoot.pendingPower = "" }
                // Nothing else on the lock screen takes keys: whatever took the focus
                // (a click anywhere, the PAM check, waking from suspend), take it back
                onActiveFocusChanged: if (!activeFocus) Qt.callLater(forceActiveFocus)
                onEnabledChanged:     if (enabled) forceActiveFocus()
            }
            Text {
                anchors { left: parent.left; leftMargin: 26; verticalCenter: parent.verticalCenter }
                visible: input.text === ""
                text: root.lockRoot.pendingPower === "reboot"   ? "Password to restart"
                    : root.lockRoot.pendingPower === "shutdown" ? "Password to shut down"
                    :                                             "Password"
                font.family: Theme.textFont; font.pixelSize: 18
                color: Qt.alpha(Theme.fgMain, 0.45)
            }

            // Go
            Rectangle {
                anchors { right: parent.right; rightMargin: 7; verticalCenter: parent.verticalCenter }
                width: 48; height: 48; radius: 24
                color: input.text !== "" ? Theme.accent : Theme.subtleFill
                Behavior on color { ColorAnimation { duration: 150 } }
                Text {
                    anchors.centerIn: parent
                    visible: !root.lockRoot.checking
                    text: "󰁔"
                    font.family: Theme.iconFont; font.pixelSize: 18
                    color: input.text !== "" ? Theme.fgOnAccent : Theme.fgMuted
                }
                Text {
                    anchors.centerIn: parent
                    visible: root.lockRoot.checking
                    text: "󰑐"
                    font.family: Theme.iconFont; font.pixelSize: 18
                    color: Theme.fgOnAccent
                    RotationAnimation on rotation { running: root.lockRoot.checking; from: 0; to: 360; duration: 800; loops: Animation.Infinite }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.lockRoot.submit(input.text) }
            }
        }

        // Chips under the field
        Row {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 14
            Layout.preferredHeight: 34
            spacing: 8

            Chip { visible: Svc.Toasts.capsLock; text: "Caps Lock is on"; tint: Theme.accent }
            Chip { visible: !Svc.Toasts.numLock; text: "Num Lock is off"; tint: Theme.accent }
            Chip { visible: root.lockRoot.error !== ""; text: root.lockRoot.error; tint: Theme.accentRed }
            Chip {
                visible: root.lockRoot.pendingPower !== "" && root.lockRoot.error === ""
                text: "Enter your password to " + (root.lockRoot.pendingPower === "reboot" ? "restart" : "shut down")
                tint: Theme.accent
            }
            Rectangle {
                visible: root.lockRoot.pendingPower !== ""
                width: cancelText.implicitWidth + 28; height: 34; radius: 17
                color: cancelMouse.containsMouse ? Theme.subtleFillHover : Theme.subtleFill
                Text { id: cancelText; anchors.centerIn: parent; text: "Cancel"; font.family: Theme.textFont; font.pixelSize: 14; font.weight: 700; color: Theme.fgMain }
                MouseArea { id: cancelMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { root.lockRoot.pendingPower = ""; input.forceActiveFocus() } }
            }
        }
    }

    component Chip: Rectangle {
        property string text: ""
        property color  tint: Theme.accent
        width: chipText.implicitWidth + 28
        height: 34
        radius: 17
        color: Qt.alpha(tint, 0.16)
        Text { id: chipText; anchors.centerIn: parent; text: parent.text; font.family: Theme.textFont; font.pixelSize: 14; font.weight: 700; color: parent.tint }
    }

    // Hyprland doesn't blur a lock surface, but the frame behind is blurred
    // already, so a lighter fill reads like the Dashboard's frosted tiles
    component Tile: Rectangle {
        radius: Theme.radiusOuter
        color: Qt.alpha(Theme.bgCard, 0.55)
        border.width: 1
        border.color: Theme.border
    }

    // ── LEFT: MUSIC + WEATHER ─────────────────────────────────────────────────
    ColumnLayout {
        anchors { left: parent.left; bottom: parent.bottom; margins: 56 }
        width: 410
        spacing: 12
        opacity: root.shown && !root.out ? 1 : 0
        transform: Translate { x: root.out ? -420 : (root.shown ? 0 : -60); Behavior on x { SpringAnimation { spring: 3; damping: 0.35; epsilon: 0.5 } } }
        Behavior on opacity { NumberAnimation { duration: 320 } }

        Tile {
            readonly property var player: Svc.Media.active
            visible: player !== null
            Layout.fillWidth: true
            Layout.preferredHeight: 128

            RowLayout {
                anchors { fill: parent; margins: 18 }
                spacing: 16

                Rectangle {
                    Layout.preferredWidth: 90; Layout.preferredHeight: 90
                    radius: 20
                    color: Theme.bgItem
                    Rectangle { id: coverMask; anchors.fill: parent; radius: 20; visible: false }
                    Image {
                        anchors.fill: parent
                        source: parent.parent.parent.player?.trackArtUrl ?? ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        layer.enabled: true
                        layer.effect: OpacityMask { maskSource: coverMask }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Text {
                        Layout.fillWidth: true
                        text: parent.parent.parent.player?.trackTitle ?? ""
                        elide: Text.ElideRight
                        font.family: Theme.textFont; font.pixelSize: 17; font.weight: 800
                        color: Theme.fgMain
                    }
                    Text {
                        Layout.fillWidth: true
                        text: parent.parent.parent.player?.trackArtist ?? ""
                        elide: Text.ElideRight
                        font.family: Theme.textFont; font.pixelSize: 14
                        color: Theme.fgMuted
                    }
                    Row {
                        Layout.topMargin: 4
                        spacing: 6
                        Repeater {
                            model: [{ g: "󰒮", a: "previous" }, { g: "󰐊", a: "toggle" }, { g: "󰒭", a: "next" }]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property var player: Svc.Media.active
                                readonly property bool main: modelData.a === "toggle"
                                width: 38; height: 38; radius: 19
                                color: main ? Theme.accent : (btn.containsMouse ? Theme.subtleFillHover : Theme.subtleFill)
                                Text {
                                    anchors.centerIn: parent
                                    text: parent.main && parent.player?.isPlaying ? "󰏤" : parent.modelData.g
                                    font.family: Theme.iconFont; font.pixelSize: 17
                                    color: parent.main ? Theme.fgOnAccent : Theme.fgMain
                                }
                                MouseArea {
                                    id: btn
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        const p = parent.player
                                        if (!p) return
                                        if (parent.modelData.a === "toggle") p.togglePlaying()
                                        else if (parent.modelData.a === "next") p.next()
                                        else p.previous()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Tile {
            visible: Svc.Weather.current !== null
            Layout.fillWidth: true
            Layout.preferredHeight: 94
            RowLayout {
                anchors { fill: parent; leftMargin: 22; rightMargin: 22 }
                spacing: 14
                Text { text: Svc.Weather.current?.icon ?? ""; font.family: Theme.iconFont; font.pixelSize: 41; color: Theme.accent }
                ColumnLayout {
                    spacing: 0
                    Text { text: (Svc.Weather.current?.temp ?? "--") + "°"; font.family: Theme.textFont; font.pixelSize: 31; font.weight: 800; color: Theme.fgMain }
                    Text { text: Svc.Weather.current?.desc ?? ""; font.family: Theme.textFont; font.pixelSize: 14; color: Theme.fgMuted }
                }
            }
        }
    }

    // ── RIGHT: WHILE AWAY + BATTERY ───────────────────────────────────────────
    ColumnLayout {
        anchors { right: parent.right; bottom: parent.bottom; margins: 56 }
        width: 410
        spacing: 12
        opacity: root.shown && !root.out ? 1 : 0
        transform: Translate { x: root.out ? 420 : (root.shown ? 0 : 60); Behavior on x { SpringAnimation { spring: 3; damping: 0.35; epsilon: 0.5 } } }
        Behavior on opacity { NumberAnimation { duration: 320 } }

        // Notifications since the lock, counted per app (no content on a lock screen)
        Tile {
            id: away
            property var perApp: []
            property int total: 0
            function recount() {
                const m = Svc.NotificationService.historyModel, counts = {}
                let n = 0
                for (let i = 0; i < m.count; i++) {
                    const e = m.get(i)
                    if (e.timeMs < root.lockRoot.lockedAt) continue
                    counts[e.app] = (counts[e.app] || 0) + 1
                    n++
                }
                away.total = n
                away.perApp = Object.keys(counts).map(a => ({ app: a, n: counts[a] }))
                    .sort((a, b) => b.n - a.n).slice(0, 4)
            }
            Component.onCompleted: recount()
            Connections {
                target: Svc.NotificationService.historyModel
                function onCountChanged() { away.recount() }
            }

            visible: total > 0
            Layout.fillWidth: true
            Layout.preferredHeight: awayCol.implicitHeight + 28

            ColumnLayout {
                id: awayCol
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16; leftMargin: 18 }
                spacing: 11
                Text {
                    text: "While you were away · " + away.total
                    font.family: Theme.textFont; font.pixelSize: 13; font.weight: 700
                    font.letterSpacing: 0.6; font.capitalization: Font.AllUppercase
                    color: Qt.alpha(Theme.fgMain, 0.62)
                }
                Repeater {
                    model: away.perApp
                    delegate: RowLayout {
                        required property var modelData
                        spacing: 10
                        Rectangle {
                            Layout.preferredWidth: 36; Layout.preferredHeight: 36
                            radius: 18
                            color: Qt.alpha(Theme.accent, 0.15)
                            Text { anchors.centerIn: parent; text: Svc.NotificationService.appIconGlyph(modelData.app); font.family: Icons.fontFor(text); font.pixelSize: 18; color: Theme.accent }
                        }
                        Text { text: modelData.app; font.family: Theme.textFont; font.pixelSize: 16; font.weight: 700; color: Theme.fgMain }
                        Text { text: modelData.n + " new"; font.family: Theme.textFont; font.pixelSize: 16; color: Theme.fgMuted }
                    }
                }
            }
        }

        Tile {
            Layout.fillWidth: true
            Layout.preferredHeight: 100
            RowLayout {
                anchors { fill: parent; leftMargin: 20; rightMargin: 20 }
                spacing: 16

                Lib.CircularProgress {
                    Layout.preferredWidth: 62; Layout.preferredHeight: 62
                    value: Svc.Battery.percent / 100
                    thickness: 5
                    gapAngle: 0
                    fgColour: Svc.Battery.charging ? Theme.accent : (Svc.Battery.percent < Svc.Battery.batWarnLow ? Theme.accentRed : Theme.accent)
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 5
                    Text {
                        text: Svc.Battery.percent + "%" + (Svc.Battery.timeText ? " · " + Svc.Battery.timeText : "")
                        font.family: Theme.textFont; font.pixelSize: 17; font.weight: 800
                        color: Theme.fgMain
                    }
                    Repeater {
                        model: [{ l: "CPU", v: Svc.SystemStats.cpu, c: Theme.accent }, { l: "RAM", v: Svc.SystemStats.ram, c: Theme.accentBlue }]
                        delegate: RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            spacing: 8
                            Text { Layout.preferredWidth: 38; text: modelData.l; font.family: Theme.textFont; font.pixelSize: 13; color: Theme.fgMuted }
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 6
                                radius: 3
                                color: Qt.alpha(Theme.fgMain, 0.12)
                                Rectangle { width: parent.width * Math.min(1, modelData.v / 100); height: 6; radius: 3; color: modelData.c }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── POWER ─────────────────────────────────────────────────────────────────
    Row {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 48 }
        spacing: 12
        opacity: root.shown && !root.out ? 1 : 0
        transform: Translate { y: root.out ? 80 : 0; Behavior on y { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } } }
        Behavior on opacity { NumberAnimation { duration: 320 } }

        Repeater {
            model: [{ a: "suspend", g: "󰤄" }, { a: "reboot", g: "󰜉" }, { a: "shutdown", g: "󰐥" }]
            delegate: Rectangle {
                required property var modelData
                readonly property bool pending: root.lockRoot.pendingPower === modelData.a
                width: 54; height: 54; radius: 27
                color: pending ? Theme.accent : (pbtn.containsMouse ? Theme.subtleFillHover : Qt.alpha(Theme.bgCard, 0.55))
                Behavior on color { ColorAnimation { duration: 150 } }
                Text {
                    anchors.centerIn: parent
                    text: modelData.g
                    font.family: Theme.iconFont; font.pixelSize: 22
                    color: parent.pending ? Theme.fgOnAccent : (modelData.a === "shutdown" ? Theme.accentRed : Theme.fgMuted)
                }
                // Restart and shut down need the password
                Rectangle {
                    visible: modelData.a !== "suspend"
                    anchors { right: parent.right; bottom: parent.bottom; margins: -3 }
                    width: 21; height: 21; radius: 10.5
                    color: Theme.bgCard
                    Text { anchors.centerIn: parent; text: "󰌾"; font.family: Theme.iconFont; font.pixelSize: 10; color: Theme.accent }
                }
                MouseArea {
                    id: pbtn
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { root.lockRoot.power(modelData.a); input.forceActiveFocus() }
                }
            }
        }
    }
}
