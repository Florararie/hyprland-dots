import QtQuick
import "../core"

// Draggable scrollbar for the settings page.
Item {
    id: scrollbar

    property var flick: null
    anchors.top: flick.top
    anchors.bottom: flick.bottom
    anchors.right: parent.right
    anchors.rightMargin: 1
    width: 12
    visible: flick.contentHeight > flick.height + 1

    readonly property real maxScroll: Math.max(0, flick.contentHeight
                                               - flick.height)

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 4
        radius: 2
        color: Theme.alpha(Theme.onSurface, 0.05)
    }

    Rectangle {
        id: thumb
        anchors.right: parent.right
        anchors.rightMargin: 4
        width: 4
        radius: 2
        height: Math.max(24, scrollbar.height * scrollbar.height
                             / Math.max(1, flick.contentHeight))
        y: (scrollbar.height - height)
           * flick.contentY
           / Math.max(1, scrollbar.maxScroll)
        color: Theme.alpha(Theme.onSurface, dragArea.pressed ? 0.4 : 0.22)

        Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }

    MouseArea {
        id: dragArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        preventStealing: true

        property real grabOffset: 0

        onPressed: function (mouse) {
            var maxY = Math.max(0, scrollbar.height - thumb.height);
            var local = Math.max(0, Math.min(thumb.height, mouse.y - thumb.y));
            // A press away from the thumb grabs it by its centre
            // instead of jumping the content by a thumb-length.
            if (mouse.y < thumb.y || mouse.y > thumb.y + thumb.height)
                local = thumb.height / 2;
            grabOffset = local;
            dragTo(mouse.y);
        }

        onPositionChanged: function (mouse) {
            if (pressed)
                dragTo(mouse.y);
        }

        onWheel: function (wheel) {
            var next = flick.contentY - wheel.angleDelta.y / 2;
            flick.contentY = Theme.clamp(next, 0, scrollbar.maxScroll);
            wheel.accepted = true;
        }

        function dragTo(mouseY) {
            var maxY = Math.max(0, scrollbar.height - thumb.height);
            if (maxY <= 0 || scrollbar.maxScroll <= 0)
                return;
            var target = Math.max(0, Math.min(maxY, mouseY - grabOffset));
            flick.contentY = target / maxY * scrollbar.maxScroll;
        }
    }
}

