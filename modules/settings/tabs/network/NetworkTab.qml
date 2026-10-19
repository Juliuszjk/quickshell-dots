import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../../theme.js" as Theme

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    property var activeNetwork: null
    property bool isMobileView: width < 900

    function clearSelection() {
        activeNetwork = null
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: 30
        spacing: 40

        // LEFT COLUMN (Network List)
        NetworkLeft {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: root.isMobileView ? 100 : 60
            rootTab: root
            
            // Hide list in mobile view if a network is selected
            visible: !root.isMobileView || root.activeNetwork === null
        }

        // VERTICAL SEPARATOR
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            color: Theme.outline
            visible: !root.isMobileView
        }

        // RIGHT COLUMN (Network Details)
        NetworkRight {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: root.isMobileView ? 100 : 40
            rootTab: root
            isMobile: root.isMobileView

            // Show in desktop, or in mobile ONLY when network is selected
            visible: !root.isMobileView || root.activeNetwork !== null
        }
    }
}
