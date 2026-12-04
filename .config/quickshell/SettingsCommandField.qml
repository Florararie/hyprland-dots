import QtQuick

Rectangle {
        id: field

        property string value: ""
        property string placeholder: ""
        signal committed(string value)

        width: 360
        height: 30
        radius: 7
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
            font.pixelSize: Theme.fontXs
            clip: true
            selectByMouse: true
            onEditingFinished: field.committed(text)
            onAccepted: field.committed(text)
            onTextChanged: {
                if (!activeFocus)
                    cursorPosition = 0;
            }
            onActiveFocusChanged: {
                if (!activeFocus) {
                    field.committed(text);
                    cursorPosition = 0;
                } else {
                    cursorPosition = text.length;
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: field.placeholder
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }
        }
    }
