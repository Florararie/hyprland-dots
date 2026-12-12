import QtQuick
import QtQuick.Effects
import "../core"

// One wallpaper cell: rounded thumbnail, name and selection outline.
Item {
    id: wallCell

    property string path: ""
    property int cellIndex: 0
    property bool current: false
    property bool selected: false

    signal picked(string path, int index)

    readonly property string fileName: wallCell.path.substring(
                                           wallCell.path.lastIndexOf("/") + 1)

    Rectangle {
        anchors.fill: parent
        anchors.margins: 5
        radius: 12
        color: Theme.alpha(Theme.surfaceContainer, 0.9)
        // One outline only: the item the keyboard/pointer is currently on.
        // The applied wallpaper keeps its pink filename but no second border.
        border.width: wallCell.selected ? 2 : 1
        border.color: wallCell.selected
                      ? Theme.primary
                      : wallTouch.containsMouse
                        ? Theme.alpha(Theme.secondary, 0.5)
                        : Theme.alpha(Theme.onSurface, 0.07)

        Behavior on border.color {
            ColorAnimation { duration: Theme.animFast }
        }
    }

    // Rounded thumbnail. A plain clip is rectangular in Qt Quick, so the
    // image is masked with a rounded rectangle to follow the card's corners.
    Item {
        id: thumbFrame
        anchors.fill: parent
        anchors.margins: 8
        anchors.bottomMargin: 30

        Image {
            id: thumbSource
            anchors.fill: parent
            source: "file://" + wallCell.path
            sourceSize.width: 360
            sourceSize.height: 220
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            cache: false
            visible: false
            layer.enabled: true
        }
    }

    Rectangle {
        id: thumbMask
        anchors.fill: thumbFrame
        radius: 8
        // Matches the card behind it, so the mask itself is invisible where
        // the effect does not cover it.
        color: Theme.alpha(Theme.surfaceContainer, 0.9)
        layer.enabled: true
    }

    MultiEffect {
        anchors.fill: thumbFrame
        source: thumbSource
        maskEnabled: true
        maskSource: thumbMask
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 9
        text: wallCell.fileName
        color: wallCell.current ? Theme.primary : Theme.onSurfaceVariant
        elide: Text.ElideMiddle
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
    }

    MouseArea {
        id: wallTouch
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: wallCell.picked(wallCell.path, wallCell.cellIndex)
    }
}
