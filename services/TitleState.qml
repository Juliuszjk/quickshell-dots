pragma Singleton
import QtQuick
import QtCore

Item {
    id: root
    visible: false

    // ── STATE ─────────────────────────────────────────────────────────────────
    readonly property alias useAccentColor: _settings.useAccentColor

    function toggle() { _settings.useAccentColor = !_settings.useAccentColor }

    Settings {
        id: _settings
        category: "TitleCenter"
        property bool useAccentColor: false
    }
}
