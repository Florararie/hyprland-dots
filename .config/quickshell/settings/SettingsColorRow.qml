import QtQuick
import "../core"
import "../bar"

// One palette entry: swatch, label, reset and hex field.
Rectangle {
    id: colorRow
    property var panel
    property string colorKey: ""
    property string colorLabel: ""
    readonly property color currentColor: panel.settings.colorValue(colorKey)
    // Only a real deviation from the active theme counts as an override;
    // an entry equal to the theme colour is still "not modified".
    readonly property bool overridden: {
        if (!panel.settings.theme)
            return false;
        var value = panel.settings.theme[colorKey];
        if (typeof value !== "string")
            return false;
        return value.toLowerCase()
               !== String(panel.settings.baseColor(colorKey)).toLowerCase();
    }
    readonly property bool pickerOpen: panel.pickerKey === colorKey

    width: parent ? parent.width : 0
    height: 46
    radius: 8
    color: colorHover.hovered || pickerOpen
           ? Theme.alpha(Theme.onSurface, 0.04)
           : "transparent"

    HoverHandler { id: colorHover }

    onCurrentColorChanged: {
        if (!hexInput.activeFocus)
            hexInput.text = currentColor.toString();
    }

    Rectangle {
        id: swatch
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        width: 22
        height: 22
        radius: 6
        color: colorRow.currentColor
        border.width: colorRow.pickerOpen ? 2 : 1
        border.color: colorRow.pickerOpen ? Theme.primary
                                          : Theme.alpha(Theme.onSurface, 0.25)

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (colorRow.pickerOpen)
                    panel.cancelPicker();
                else
                    panel.openPicker(colorRow.colorKey);
            }
        }
    }

    Text {
        id: labelText
        anchors.left: swatch.right
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: colorRow.colorLabel
        color: Theme.onSurface
        font.family: Theme.fontFamily
        font.pixelSize: Theme.uiBody
    }

    // The label is part of the swatch's hit area; only the hex field and the
    // reset button stay separate.
    MouseArea {
        anchors.left: labelText.left
        anchors.right: resetButton.visible ? resetButton.left : hexBox.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (colorRow.pickerOpen)
                panel.cancelPicker();
            else
                panel.openPicker(colorRow.colorKey);
        }
    }

    BarButton {
        id: resetButton
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        visible: colorRow.overridden
        label: "Reset"
        horizontalPadding: 8
        labelSize: Theme.uiBody
        onClicked: panel.settings.clearColor(colorRow.colorKey)
    }

    Rectangle {
        id: hexBox
        anchors.right: resetButton.visible ? resetButton.left : parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 96
        height: 30
        radius: 8
        color: Theme.alpha(Theme.onSurface, 0.035)
        border.width: 1
        border.color: hexInput.activeFocus
                      ? Theme.alpha(Theme.primary, 0.4)
                      : Theme.alpha(Theme.onSurface, 0.08)

        TextInput {
            id: hexInput
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            verticalAlignment: TextInput.AlignVCenter
            text: colorRow.currentColor.toString()
            color: Theme.onSurface
            selectionColor: Theme.secondary
            selectedTextColor: Theme.background
            font.family: Theme.fontFamily
            font.pixelSize: Theme.uiBody
            clip: true
            selectByMouse: true
            onAccepted: commit()
            onEditingFinished: commit()
            Keys.onEscapePressed: function (event) {
                text = colorRow.currentColor.toString();
                panel.focusKeys();
                event.accepted = true;
            }

            function commit() {
                if (panel.settings.isHexColor(text)) {
                    panel.settings.setColor(colorRow.colorKey, text);
                } else {
                    text = colorRow.currentColor.toString();
                }
            }
        }
    }
}
