import QtQuick

Item {
    id: root

    property string label: ""
    property string description: ""
    default property alias control: slot.data

    implicitHeight: Math.max(textColumn.implicitHeight, slot.implicitHeight) + 16

    Column {
        id: textColumn
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, parent.width - slot.implicitWidth - 20)
        spacing: 2

        Text {
            width: parent.width
            text: root.label
            color: Theme.onSurface
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.weight: Font.Medium
        }

        Text {
            width: parent.width
            visible: root.description !== ""
            text: root.description
            color: Theme.outlineVariant
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }

    Item {
        id: slot
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: childrenRect.width
        implicitHeight: childrenRect.height
    }
}
