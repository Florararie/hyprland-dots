import QtQuick
import "../core"

// Two labelled command fields on one line, used by CustomModulesEditor.
// Labels and fields stay aligned across both pairs.
Row {
    id: root

    property string leftLabel: ""
    property string leftValue: ""
    property string rightLabel: ""
    property string rightValue: ""

    readonly property int labelWidth: 74
    readonly property real fieldWidth: Math.max(80,
                                                (width - labelWidth * 2
                                                 - spacing * 3) / 2)

    signal leftCommitted(string value)
    signal rightCommitted(string value)

    width: parent ? parent.width : 0
    height: 32
    spacing: 8

    component Field: Rectangle {
        id: field

        property string value: ""
        property string placeholder: ""
        signal committed(string value)

        height: 32
        radius: 8
        color: Theme.alpha(Theme.onSurface, 0.035)
        border.width: 1
        border.color: input.activeFocus
                      ? Theme.alpha(Theme.primary, 0.4)
                      : Theme.alpha(Theme.onSurface, 0.08)

        TextInput {
            id: input
            anchors.fill: parent
            anchors.leftMargin: 9
            anchors.rightMargin: 9
            verticalAlignment: TextInput.AlignVCenter
            text: field.value
            color: Theme.onSurface
            selectionColor: Theme.secondary
            selectedTextColor: Theme.background
            font.family: Theme.fontFamily
            font.pixelSize: Theme.uiBody
            clip: true
            selectByMouse: true
            onEditingFinished: field.committed(text)
            onAccepted: field.committed(text)
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 9
            anchors.right: parent.right
            anchors.rightMargin: 9
            visible: input.text === "" && !input.activeFocus
            text: field.placeholder
            color: Theme.outlineVariant
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.uiBody
        }
    }

    Text {
        width: root.labelWidth
        height: root.height
        verticalAlignment: Text.AlignVCenter
        text: root.leftLabel
        color: Theme.outlineVariant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.uiHint
    }

    Field {
        width: root.fieldWidth
        value: root.leftValue
        placeholder: "command or action:name"
        onCommitted: function (value) { root.leftCommitted(value); }
    }

    Text {
        width: root.labelWidth
        height: root.height
        verticalAlignment: Text.AlignVCenter
        text: root.rightLabel
        color: Theme.outlineVariant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.uiHint
    }

    Field {
        width: root.fieldWidth
        value: root.rightValue
        placeholder: "command or action:name"
        onCommitted: function (value) { root.rightCommitted(value); }
    }
}
