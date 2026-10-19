import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../../theme.js" as Theme
import "../../../../components/widgets"

// BluetoothTab — Settings → Bluetooth: device list and details side by side, one
// pane at a time on narrow windows.

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    property var activeDevice: null
    property bool isMobileView: width < 900

    function clearSelection() {
        activeDevice = null
    }

    BluetoothRoot {
        id: btCtx
    }

    Component.onCompleted: btCtx.refreshStatus()

    RowLayout {
        anchors.fill: parent
        anchors.margins: 30
        spacing: 40

        // LEFT COLUMN (Device List)
        BluetoothLeft {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: root.isMobileView ? 100 : 60
            btContext: btCtx
            rootTab: root
            
            // Hide list in mobile view if a device is selected
            visible: !root.isMobileView || root.activeDevice === null
        }

        // VERTICAL SEPARATOR
        Separator {
            vertical: true
            visible: !root.isMobileView
        }

        // RIGHT COLUMN (Device Details)
        BluetoothRight {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredWidth: root.isMobileView ? 100 : 40
            btContext: btCtx
            rootTab: root
            isMobile: root.isMobileView

            // Show in desktop, or in mobile ONLY when device is selected
            visible: !root.isMobileView || root.activeDevice !== null
        }
    }
}
