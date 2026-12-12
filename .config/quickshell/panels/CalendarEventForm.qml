import QtQuick
import "../core"
import "../components"

// Inline "new event" composer for the calendar's selected day.
Rectangle {
    id: formRoot

    property bool active: false
    property date selectedDate: new Date()
    property bool busy: false
    property bool repeatYearly: false
    property string error: ""

    signal saveRequested(string title, string time, string notes, bool repeat)
    signal cancelRequested()

    visible: formRoot.active
    width: parent ? parent.width : 0
    height: inner.implicitHeight + 18

    function reset() {
        titleInput.text = "";
        timeInput.text = "";
        notesInput.text = "";
        repeatYearly = false;
    }

    function focusTitle() {
        titleInput.forceActiveFocus();
    }

    function submit() {
        formRoot.saveRequested(titleInput.text, timeInput.text,
                               notesInput.text, repeatYearly);
    }

    onActiveChanged: {
        if (formRoot.active)
            reset();
    }
    radius: 10
    color: Theme.alpha(Theme.surfaceContainer, 0.75)
    border.width: 1
    border.color: Theme.alpha(Theme.secondary, 0.35)

    Column {
        id: inner
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Text {
            width: parent.width
            text: "New event · " + Qt.formatDateTime(formRoot.selectedDate, "ddd d MMM")
            color: Theme.onSurfaceVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }

        Rectangle {
            width: parent.width
            height: 30
            radius: 8
            color: Theme.alpha(Theme.background, 0.55)
            border.width: 1
            border.color: titleInput.activeFocus
                          ? Theme.alpha(Theme.secondary, 0.55)
                          : Theme.alpha(Theme.onSurface, 0.10)

            TextInput {
                id: titleInput
                anchors.fill: parent
                anchors.leftMargin: 9
                anchors.rightMargin: 9
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.onSurface
                selectionColor: Theme.secondary
                selectedTextColor: Theme.background
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                clip: true

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: titleInput.text === ""
                    text: "Event title"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                }

                Keys.onEscapePressed: function (event) {
                    formRoot.cancelRequested();
                    event.accepted = true;
                }
            }
        }

        Row {
            width: parent.width
            spacing: 6

            Rectangle {
                width: 78
                height: 28
                radius: 8
                color: Theme.alpha(Theme.background, 0.55)
                border.width: 1
                border.color: timeInput.activeFocus
                              ? Theme.alpha(Theme.secondary, 0.55)
                              : Theme.alpha(Theme.onSurface, 0.10)

                TextInput {
                    id: timeInput
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.onSurface
                    selectionColor: Theme.secondary
                    selectedTextColor: Theme.background
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    clip: true
                    maximumLength: 5

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: timeInput.text === ""
                        text: "HH:MM"
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSm
                    }
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 62
                height: 28
                radius: 8
                color: saveTouch.containsMouse
                       ? Theme.primary
                       : Theme.alpha(Theme.primary, 0.88)

                Text {
                    anchors.centerIn: parent
                    text: formRoot.busy ? "Saving…" : "Save"
                    color: Theme.background
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    font.weight: Font.Medium
                }

                MouseArea {
                    id: saveTouch
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: formRoot.submit()
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Cancel"
                color: Theme.onSurfaceVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -5
                    cursorShape: Qt.PointingHandCursor
                    onClicked: formRoot.cancelRequested()
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 28
            radius: 8
            color: Theme.alpha(Theme.background, 0.55)
            border.width: 1
            border.color: notesInput.activeFocus
                          ? Theme.alpha(Theme.secondary, 0.55)
                          : Theme.alpha(Theme.onSurface, 0.10)

            TextInput {
                id: notesInput
                anchors.fill: parent
                anchors.leftMargin: 9
                anchors.rightMargin: 9
                verticalAlignment: TextInput.AlignVCenter
                color: Theme.onSurface
                selectionColor: Theme.secondary
                selectedTextColor: Theme.background
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                clip: true
                maximumLength: 200

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: notesInput.text === ""
                    text: "Notes (optional)"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                }
            }
        }

        Item {
            width: parent.width
            height: 24

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Repeat every year"
                color: Theme.onSurfaceVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }

            Toggle {
                id: repeatToggle
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: formRoot.repeatYearly
                onToggled: function (checked) { formRoot.repeatYearly = checked; }
            }
        }

        Text {
            visible: formRoot.error !== ""
            width: parent.width
            text: formRoot.error
            color: Theme.error
            wrapMode: Text.WordWrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }
}
