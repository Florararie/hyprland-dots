import QtQuick
import "../core"

// Overlay listing every available MPRIS player.
Rectangle {
    id: menu

    property var media: null
    property var player: null
    property bool open: false

    signal sourcePicked(var source)

    anchors.fill: parent
    visible: menu.open
    radius: 12
    color: Theme.alpha(Theme.onSurface, 0.025)
    border.width: 1
    border.color: Theme.alpha(Theme.onSurface, 0.07)

    ListView {
        id: sourceList
        anchors.fill: parent
        anchors.margins: 6
        clip: true
        spacing: 4
        model: menu.media ? menu.media.players : []

        delegate: Rectangle {
            id: sourceRow
            required property var modelData
            readonly property bool selected: menu.player === modelData

            width: sourceList.width
            height: 48
            radius: 8
            color: selected
                   ? Theme.alpha(Theme.primary, 0.13)
                   : sourceTouchRow.containsMouse
                     ? Theme.alpha(Theme.onSurface, 0.05)
                     : "transparent"

            Column {
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.right: sourceCheck.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Text {
                    width: parent.width
                    text: sourceRow.modelData.identity
                    color: sourceRow.selected ? Theme.primary : Theme.onSurface
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.weight: Font.Medium
                }

                Text {
                    width: parent.width
                    text: sourceRow.modelData.trackTitle !== ""
                          ? sourceRow.modelData.trackTitle
                          : sourceRow.modelData.isPlaying ? "Playing" : "Paused"
                    color: Theme.outlineVariant
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }

            Text {
                id: sourceCheck
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                visible: sourceRow.selected
                text: "\uf00c"
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(10)
            }

            MouseArea {
                id: sourceTouchRow
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: menu.sourcePicked(sourceRow.modelData)
            }
        }
    }
}
