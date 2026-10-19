import QtQuick
import QtQuick.Layouts
import "../../theme.js" as Theme
import "../../components/widgets"

// Content — Settings window body: the sidebar and the loaded tab page.

RowLayout {
    id: rootLayout
    spacing: 20

    property alias sidebar: sidebar

    Sidebar {
        id: sidebar
        Layout.fillHeight: true
        // implicitWidth, not a binding to the layout, avoids a width binding loop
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
