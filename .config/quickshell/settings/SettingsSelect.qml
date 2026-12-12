import QtQuick
import "../core"

// Small dropdown used by the settings pages.
//
// The list is drawn by SettingsPanel (openSelect) rather than by a popup: the
// settings window is a full-screen layer surface with its own dismiss
// backdrop, and a QtQuick.Controls popup both rendered under the card content
// and let outside clicks reach that backdrop.
Item {
    id: root

    property var panel: null
    property var options: []
    property string value: ""
    property string placeholder: "Select"
    property string emptyText: "Nothing available"

    signal selected(string value)

    implicitWidth: 200
    implicitHeight: 32
    width: implicitWidth
    height: implicitHeight

    readonly property bool expanded: panel !== null
                                     && panel.selectItem === root

    function optionValue(option) {
        return typeof option === "string" ? option : String(option.value);
    }

    function optionLabel(option) {
        return typeof option === "string" ? option : String(option.label);
    }

    readonly property string currentLabel: {
        for (var i = 0; i < options.length; i++) {
            if (optionValue(options[i]) === value)
                return optionLabel(options[i]);
        }
        return value === "" ? placeholder : value;
    }

    // Picked from the panel overlay. `value` stays bound to whatever owns
    // the setting, so only the selection is announced here.
    function choose(next) {
        selected(next);
    }

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: touch.containsMouse || root.expanded
               ? Theme.alpha(Theme.onSurface, 0.08)
               : Theme.alpha(Theme.onSurface, 0.035)
        border.width: 1
        border.color: root.expanded ? Theme.alpha(Theme.primary, 0.45)
                                    : Theme.alpha(Theme.onSurface, 0.09)

        Behavior on color { ColorAnimation { duration: Theme.animFast } }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 9
            anchors.right: arrow.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            text: root.options.length === 0 ? root.emptyText : root.currentLabel
            color: root.options.length === 0 ? Theme.outlineVariant : Theme.onSurface
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.uiBody
        }

        Text {
            id: arrow
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: "▾"
            color: Theme.onSurfaceVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.uiBody
        }

        MouseArea {
            id: touch
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: root.options.length > 0
            onClicked: {
                if (root.panel)
                    root.panel.openSelect(root);
            }
        }
    }
}
