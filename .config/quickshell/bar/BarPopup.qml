import QtQuick
import Quickshell
import "../core"

// A panel popup attached under the bar. Handles the shared anchoring, the
// sunshade slide and the attached shoulders so each panel only declares its
// content and width.
PopupWindow {
    id: popup

    property var panelBar: null
    property Item anchorItem: null
    property bool open: false
    property real contentWidth: 0
    property real contentHeight: 0

    default property alias content: slot.data

    visible: popup.open
    color: "transparent"
    implicitWidth: popup.contentWidth + (popup.panelBar ? popup.panelBar.panelFlare * 2 : 0)
    implicitHeight: popup.contentHeight

    // Position by the popup's left edge and let it grow down and right. The
    // left edge is clamped inside the bar, so a panel that changes height (or
    // width) while open cannot end up partly off screen.
    readonly property real anchorX: {
        if (!popup.panelBar || !popup.anchorItem)
            return 0;
        return popup.panelBar.popupAnchorLeft(popup.implicitWidth)
               - popup.anchorItem.x;
    }

    anchor {
        item: popup.anchorItem
        rect: Qt.rect(popup.anchorX,
                      popup.panelBar ? popup.panelBar.popupOffsetY() : 0, 1, 1)
        edges: Edges.Top | Edges.Left
        gravity: Edges.Bottom | Edges.Right
        adjustment: PopupAdjustment.Slide
    }

    onClosed: {
        if (popup.open && popup.panelBar)
            popup.panelBar.openPanel = "";
    }

    // The panel is pulled down from under the bar like a sunshade: it slides
    // down from behind the bar, and the shoulders that attach it to the bar
    // only come into view as it settles.
    component PanelSlot: Item {
        id: slot
        property bool shown: false
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: popup.panelBar ? popup.panelBar.panelFlare : 0
        anchors.rightMargin: popup.panelBar ? popup.panelBar.panelFlare : 0
        height: parent.height
        y: shown ? 0 : -height
        opacity: shown ? 1 : 0
        // Popout surfaces take the keyboard while they are open, so the
        // Escape handler lives with them rather than on the bar.
        focus: shown
        Keys.onEscapePressed: if (popup.panelBar) popup.panelBar.openPanel = "";
        Behavior on y {
            NumberAnimation {
                duration: Theme.animSlow
                easing.type: Easing.OutQuint
            }
        }
        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
    }

    PanelSlot {
        id: slot
        shown: popup.visible
    }
}
