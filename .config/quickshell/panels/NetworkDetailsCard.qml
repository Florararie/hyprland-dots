import QtQuick
import "../core"

// Expandable IP / gateway / DNS details for the active connection.
Item {
    id: root

    property bool available: false
    property bool expanded: false
    property var rows: []

    signal toggle()

    width: parent ? parent.width : 0
    height: (root.available ? header.height : 0)
            + (root.expanded && root.available ? card.height + 4 : 0)

    Item {
        id: header
        visible: root.available
        width: parent.width
        height: 18

        Text {
            id: detailsGlyph
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: root.expanded ? "\uf078" : "\uf054"
            color: Theme.secondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(8)
        }

        Text {
            anchors.left: detailsGlyph.right
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: "Details"
            color: Theme.secondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggle()
        }
    }

    Rectangle {
        id: card
        visible: root.expanded && root.available
        anchors.top: header.bottom
        anchors.topMargin: 4
        width: parent.width
        height: detailsColumn.implicitHeight + 16
        radius: 10
        color: Theme.alpha(Theme.surfaceContainer, 0.55)
        border.width: 1
        border.color: Theme.alpha(Theme.onSurface, 0.07)

        Column {
            id: detailsColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            Repeater {
                model: root.rows

                delegate: Item {
                    required property var modelData

                    width: detailsColumn.width
                    height: 16

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.left: parent.left
                        anchors.leftMargin: 90
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.value
                        color: Theme.onSurfaceVariant
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }
                }
            }
        }
    }
}
