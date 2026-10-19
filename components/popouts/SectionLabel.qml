import QtQuick
import QtQuick.Controls

Label {
    property var shell
    property string sectionText: ""

    text: sectionText
    font.family: shell.fontText
    font.pixelSize: 11
    font.weight: 700
    color: shell.cMuted
    opacity: 0.8
}
