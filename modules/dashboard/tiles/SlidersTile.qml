import QtQuick
import "../../../components" as Lib
import "../../../services" as Svc
import "../../../theme.js" as Theme
import "../shared" as Shared

// SlidersTile — brightness and volume as two vertical sliders, in the spot
// where Caelestia's dashboard shows its resource bars. A right-click on the
// volume slider asks for the per-app mixer (DashTab's AppMixer), a click on its
// icon mutes.

Shared.Tile {
    id: root

    implicitWidth:  row.implicitWidth + Theme.padCard * 2
    implicitHeight: 180

    signal mixerRequested()

    function briIcon(v) { return v >= 75 ? "󰃠" : v >= 40 ? "󰃟" : "󰃞" }
    function volIcon(v) { return Svc.Audio.muted || v === 0 ? "󰝟" : v > 50 ? "󰕾" : "󰖀" }

    Row {
        id: row
        anchors.centerIn: parent
        height:  parent.height - Theme.padCard * 2
        spacing: 10

        Lib.VerticalSlider {
            height:  parent.height
            icon:    root.briIcon(value)
            from: 0; to: 100; value: Svc.Brightness.percent
            onMoved: v => Svc.Brightness.set(Math.round(v))
        }
        Lib.VerticalSlider {
            height:  parent.height
            icon:    root.volIcon(value)
            from: 0; to: Svc.Audio.maxVolume; value: Svc.Audio.volume
            onMoved: v => Svc.Audio.setVolume(Svc.Audio.sink, Math.round(v))
            // Mute keeps the level, so unmuting brings it back
            iconClickable:  true
            accentColor:    Svc.Audio.muted ? Theme.fgMuted : Theme.accent
            onIconClicked:  Svc.Audio.toggleMute(Svc.Audio.sink)
            onRightClicked: root.mixerRequested()
        }
    }
}
