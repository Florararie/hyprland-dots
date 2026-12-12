import QtQuick
import "../core"

// One labelled settings row. The control is the default child, so pages can
// put any component in the right-hand slot without a wrapper.
Item {
    id: root

    property string label: ""
    property string description: ""
    // Flashed briefly when a launcher deep link lands on this row.
    property bool highlighted: false
    default property alias control: slot.data

    implicitHeight: Math.max(textColumn.implicitHeight + 20,
                             slot.implicitHeight + 18,
                             Theme.uiRowHeight)

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: root.highlighted
               ? Theme.alpha(Theme.primary, 0.16)
               : Theme.alpha(Theme.onSurface, hover.hovered ? 0.035 : 0)
        z: -1

        Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }

    HoverHandler { id: hover }

    Column {
        id: textColumn
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, parent.width - slot.implicitWidth - 34)
        spacing: 3

        Text {
            width: parent.width
            text: root.label
            color: Theme.onSurface
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.uiBody
            font.weight: Font.Medium
        }

        Text {
            width: parent.width
            visible: root.description !== ""
            text: root.description
            color: Theme.outlineVariant
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.uiHint
            lineHeight: 1.25
        }
    }

    Item {
        id: slot
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: childrenRect.width
        implicitHeight: childrenRect.height
    }
}
