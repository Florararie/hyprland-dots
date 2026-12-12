import QtQuick
import "../core"
import "../services"

Item {
    id: root

    property MediaController media: null
    property int labelWidth: 150
    signal clicked()
    signal scrolled(int delta)

    readonly property bool hasPlayer: media !== null && media.hasPlayer

    readonly property string track: {
        if (!hasPlayer)
            return "Nothing playing";
        if (media.title === "" && media.artist === "")
            return media.identity !== "" ? media.identity : "Now playing";
        return media.artist !== "" ? media.artist + " — " + media.title : media.title;
    }

    implicitWidth: playIcon.implicitWidth + content.spacing + trackWidth
                   + (countBadge.visible
                      ? content.spacing + countBadge.width : 0)
                   + 16
    implicitHeight: 30

    // The track text is elided to labelWidth, so the module has to size
    // itself to the clamped width. Using the Row's implicitWidth kept the
    // unclamped title and left dead space at the right of the pill.
    readonly property real trackWidth: Math.min(root.labelWidth,
                                                titleText.implicitWidth)

    Rectangle {
        anchors.fill: parent
        radius: Theme.buttonRadius
        color: touch.containsMouse
               ? Theme.overlay(0.065)
               : "transparent"

        Behavior on color {
            ColorAnimation { duration: Theme.animFast }
        }
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 7

        Text {
            id: playIcon
            anchors.verticalCenter: parent.verticalCenter
            text: root.hasPlayer && root.media.player.isPlaying
                  ? "\uf04c"
                  : "\uf001"
            color: root.hasPlayer ? Theme.primary : Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(12)
        }

        Text {
            id: titleText
            anchors.verticalCenter: parent.verticalCenter
            // Shrink to the label instead of always reserving the full width;
            // this keeps the media cluster from pushing CAVA off centre.
            width: root.trackWidth
            text: root.track
            color: root.hasPlayer ? Theme.onSurface : Theme.outlineVariant
            elide: Text.ElideRight
            maximumLineCount: 1
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.weight: Font.Medium
        }

        Rectangle {
            id: countBadge
            visible: root.media !== null && root.media.multiple
            anchors.verticalCenter: parent.verticalCenter
            width: countText.implicitWidth + 8
            height: 15
            radius: 5
            color: Theme.alpha(Theme.secondary, 0.18)

            Text {
                id: countText
                anchors.centerIn: parent
                text: root.media ? root.media.players.length : ""
                color: Theme.secondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.DemiBold
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.scrolled(1)
            }
        }
    }

    MouseArea {
        id: touch
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
        onWheel: function (wheel) {
            root.scrolled(wheel.angleDelta.y > 0 ? -1 : 1);
        }
    }
}
