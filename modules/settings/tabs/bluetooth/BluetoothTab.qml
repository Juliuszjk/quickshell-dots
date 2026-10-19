import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../../theme.js" as Theme

Item {
    id: root
    Layout.fillWidth: true
    Layout.fillHeight: true

    property var activeDevice: null
    property bool isMobileView: width < 900

    function clearSelection() {
        activeDevice = null
    }

    QtObject {
        id: themeBridge
        property color cBgAlt: Theme.bgCard
        property color cPrimary: Theme.accent
        property color cFg: Theme.fgMain
        property color cMuted: Theme.fgMuted
        property color cBorder: Theme.border
        property color cRed: Theme.accentRed
        property string fontText: Theme.textFont
        property string fontIcon: Theme.iconFont
        property bool visible: true
    }

    BluetoothRoot {
        id: btCtx
        shell: themeBridge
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
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 1
            color: Theme.outline || "gray"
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
