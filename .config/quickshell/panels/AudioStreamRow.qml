import QtQuick
import "../core"
import "../components"

// One application audio stream with mute toggle and volume slider.
Item {
    id: streamRow

    property var group: null

    readonly property var audio: streamRow.group && streamRow.group.primary
                                   && streamRow.group.primary.audio
                                   ? streamRow.group.primary.audio : null
    readonly property bool isInput: streamRow.group ? streamRow.group.isInput : false

    height: 46

Text {
    id: streamIcon
    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    text: streamRow.isInput ? "\uf130" : "\uf001"
    color: streamRow.isInput ? Theme.secondary : Theme.onSurfaceVariant
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize(12)
}

Text {
    id: streamMute
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    text: streamRow.audio && streamRow.audio.muted
          ? "\uf026"
          : "\uf028"
    color: streamRow.audio && streamRow.audio.muted
           ? Theme.error
           : Theme.outlineVariant
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize(11)

    MouseArea {
        anchors.fill: parent
        anchors.margins: -6
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (!streamRow.audio)
                return;
            var muted = !streamRow.audio.muted;
            for (var i = 0; i < streamRow.group.nodes.length; i++) {
                var node = streamRow.group.nodes[i];
                if (node.audio)
                    node.audio.muted = muted;
            }
        }
    }
}

Column {
    anchors.left: streamIcon.right
    anchors.leftMargin: 9
    anchors.right: streamMute.left
    anchors.rightMargin: 10
    anchors.verticalCenter: parent.verticalCenter
    spacing: 4

    Item {
        width: parent.width
        height: 14

        Text {
            anchors.left: parent.left
            anchors.right: streamPercent.left
            anchors.rightMargin: 6
            text: streamRow.group.name
            color: Theme.onSurface
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
        }

        Text {
            id: streamPercent
            anchors.right: parent.right
            text: streamRow.audio
                  ? Math.round(streamRow.audio.volume * 100) + "%"
                  : ""
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }

    Slider {
        width: parent.width
        trackHeight: 3
        knobSize: 9
        fillColor: streamRow.isInput ? Theme.secondary : Theme.primary
        value: streamRow.audio ? streamRow.audio.volume : 0
        to: 1.0
        onMoved: function (value) {
            for (var i = 0; i < streamRow.group.nodes.length; i++) {
                var node = streamRow.group.nodes[i];
                if (node.audio)
                    node.audio.volume = value;
            }
        }
    }
}
}
