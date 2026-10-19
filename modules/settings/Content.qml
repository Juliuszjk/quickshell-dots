import QtQuick
import QtQuick.Layouts
import "../../theme.js" as Theme
import "../../components/widgets"

RowLayout {
    id: rootLayout
    spacing: 20

    property alias sidebar: sidebar

    Sidebar {
        id: sidebar
        Layout.fillHeight: true
        // Używamy implicitWidth, aby zapobiec zapętleniu szerokości
        Layout.preferredWidth: implicitWidth

        onTabChanged: (sourceUrl) => {
            contentLoader.source = sourceUrl
        }
    }

    Separator {
        vertical: true
    }

    Loader {
        id: contentLoader
        Layout.fillWidth: true
        Layout.fillHeight: true
        asynchronous: true
        source: "tabs/quickshell/QuickshellTab.qml"
    }
}
