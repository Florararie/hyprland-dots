import QtQuick
import "../core"

Item {
    id: root

    property string title: ""
    property string meta: ""

    implicitHeight: 18

    Text {
        id: titleText
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: root.title.toUpperCase()
        color: Theme.primary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSm
        font.weight: Font.DemiBold
        font.letterSpacing: 1.2
    }

    Text {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: titleText.right
        anchors.leftMargin: 16
        text: root.meta
        color: Theme.outlineVariant
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
    }
}
