import QtQuick
import Quickshell
import Quickshell.Widgets
import "../core"

Rectangle {
    id: card

    property var media: null

    width: parent ? parent.width : 0
    height: 62
    radius: 11
    color: Theme.alpha(Theme.onSurface, 0.03)
    border.width: 1
    border.color: Theme.alpha(Theme.onSurface, 0.06)

    ClippingRectangle {
        id: miniArt
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 42
        height: 42
        radius: 8
        color: Theme.alpha(Theme.secondary, 0.18)

        Text {
            anchors.centerIn: parent
            visible: miniImage.status !== Image.Ready
            text: "\uf001"
            color: Theme.secondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(16)
        }

        Image {
            id: miniImage
            anchors.fill: parent
            visible: source !== "" && status === Image.Ready
            source: card.media ? card.media.artUrl : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
        }
    }

    Column {
        anchors.left: miniArt.right
        anchors.leftMargin: 10
        anchors.right: miniControls.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            text: card.media && card.media.title !== ""
                  ? card.media.title
                  : "Nothing playing"
            color: card.media && card.media.hasPlayer ? Theme.onSurface : Theme.outlineVariant
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.weight: Font.Medium
        }

        Text {
            width: parent.width
            text: card.media && card.media.artist !== ""
                  ? card.media.artist
                  : card.media && card.media.hasPlayer
                    ? card.media.identity
                    : "Start something in your player"
            color: Theme.outlineVariant
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }

    Row {
        id: miniControls
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Text {
            visible: card.media !== null && card.media.multiple
            text: "\uf079"
            color: Theme.onSurfaceVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(11)

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                cursorShape: Qt.PointingHandCursor
                onClicked: if (card.media) card.media.cycle(1)
            }
        }

        Text {
            text: "\uf04a"
            color: card.media && card.media.player
                   && card.media.player.canGoPrevious
                   ? Theme.onSurfaceVariant : Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(11)

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                cursorShape: Qt.PointingHandCursor
                onClicked: if (card.media) card.media.previous()
            }
        }

        Text {
            text: card.media && card.media.player
                  && card.media.player.isPlaying
                  ? "\uf04c" : "\uf04b"
            color: Theme.primary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(12)

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                cursorShape: Qt.PointingHandCursor
                onClicked: if (card.media) card.media.toggle()
            }
        }

        Text {
            text: "\uf04e"
            color: card.media && card.media.player
                   && card.media.player.canGoNext
                   ? Theme.onSurfaceVariant : Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(11)

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6
                cursorShape: Qt.PointingHandCursor
                onClicked: if (card.media) card.media.next()
            }
        }
    }
}
