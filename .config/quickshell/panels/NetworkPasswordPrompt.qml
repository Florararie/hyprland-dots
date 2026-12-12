import QtQuick
import "../core"

// Inline PSK entry for an unknown network, shown between the radio toggle
// and the available-network list.
Rectangle {
    id: root

    property string target: ""
    property string notice: ""
    property bool noticeIsError: true

    signal submit(string password)
    signal cancel()

    readonly property string password: input.text

    visible: root.target !== ""
    width: parent ? parent.width : 0
    height: column.implicitHeight + 20
    radius: 10
    color: Theme.alpha(Theme.surfaceContainer, 0.8)
    border.width: 1
    border.color: Theme.alpha(Theme.secondary, 0.45)

    function clear() {
        input.text = "";
        reveal.showText = false;
    }

    function focus() {
        input.forceActiveFocus();
    }

    Column {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        Text {
            width: parent.width
            text: "Connect to " + root.target
            color: Theme.onSurface
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
            font.weight: Font.Medium
        }

        Rectangle {
            width: parent.width
            height: 32
            radius: 8
            color: Theme.alpha(Theme.background, 0.55)
            border.width: 1
            border.color: input.activeFocus
                          ? Theme.alpha(Theme.secondary, 0.6)
                          : Theme.alpha(Theme.onSurface, 0.10)

            TextInput {
                id: input
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.right: reveal.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.onSurface
                selectionColor: Theme.secondary
                selectedTextColor: Theme.background
                echoMode: reveal.showText ? TextInput.Normal : TextInput.Password
                passwordCharacter: "•"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                clip: true
                onAccepted: root.submit(input.text)

                Keys.onEscapePressed: function (event) {
                    root.cancel();
                    event.accepted = true;
                }
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: "Password"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
            }

            Text {
                id: reveal
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                property bool showText: false
                visible: input.text !== ""
                text: showText ? "\uf070" : "\uf06e"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(12)

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -5
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        reveal.showText = !reveal.showText;
                        input.forceActiveFocus();
                    }
                }
            }
        }

        Text {
            visible: root.notice !== ""
            width: parent.width
            text: root.notice
            color: root.noticeIsError ? Theme.error : Theme.success
            wrapMode: Text.WordWrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }

        Item {
            width: parent.width
            height: 26

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Cancel"
                color: Theme.onSurfaceVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -5
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.cancel()
                }
            }

            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 74
                height: 26
                radius: 7
                color: connectTouch.containsMouse
                       ? Theme.primary
                       : Theme.alpha(Theme.primary, 0.88)

                Text {
                    anchors.centerIn: parent
                    text: "Connect"
                    color: Theme.background
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    font.weight: Font.Medium
                }

                MouseArea {
                    id: connectTouch
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.submit(input.text)
                }
            }
        }
    }
}
