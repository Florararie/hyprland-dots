import QtQuick
import "../core"

Item {
    id: root

    property real value: 0
    property real from: 0
    property real to: 1
    property color fillColor: Theme.primary
    property color trackColor: Theme.alpha(Theme.onSurface, 0.12)
    property real trackHeight: 4
    property real knobSize: 11
    property bool interactive: true

    readonly property bool dragging: drag.pressed

    signal moved(real value)
    signal committed(real value)

    implicitHeight: 20

    readonly property real ratio: root.to > root.from
                                  ? Theme.clamp((root.value - root.from) / (root.to - root.from), 0, 1)
                                  : 0

    function valueAt(x) {
        return root.from + Theme.clamp(x / Math.max(1, root.width), 0, 1) * (root.to - root.from);
    }

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: root.trackHeight
        radius: height / 2
        color: root.trackColor
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(root.ratio * parent.width, root.ratio > 0 ? root.trackHeight : 0)
        height: root.trackHeight
        radius: height / 2
        color: root.fillColor

        Behavior on width {
            enabled: !drag.pressed
            NumberAnimation {
                duration: Theme.animFast
                easing.type: Easing.OutCubic
            }
        }
    }

    Rectangle {
        id: knob
        width: root.knobSize
        height: root.knobSize
        radius: 4
        anchors.verticalCenter: parent.verticalCenter
        x: Theme.clamp(root.ratio * parent.width - width / 2, -width / 2, parent.width - width / 2)
        color: Theme.background
        border.width: 2
        border.color: root.fillColor
        visible: root.interactive

        Behavior on x {
            enabled: !drag.pressed
            NumberAnimation {
                duration: Theme.animFast
                easing.type: Easing.OutCubic
            }
        }
    }

    MouseArea {
        id: drag
        anchors.fill: parent
        anchors.topMargin: -6
        anchors.bottomMargin: -6
        enabled: root.interactive
        cursorShape: Qt.PointingHandCursor
        preventStealing: true

        onPressed: function (mouse) {
            root.moved(root.valueAt(mouse.x));
        }
        onPositionChanged: function (mouse) {
            if (pressed)
                root.moved(root.valueAt(mouse.x));
        }
        onReleased: function (mouse) {
            root.committed(root.valueAt(mouse.x));
        }
    }
}
