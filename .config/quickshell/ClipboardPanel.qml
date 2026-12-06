import QtQuick

// Clipboard history backed by cliphist. The shell runs the history watcher and
// hands the already-parsed rows in, so this file only renders and emits the
// copy/delete/clear intents.
Item {
    id: root

    property var entries: []
    property bool active: false
    property var copy: function (id) {}
    property var remove: function (id) {}
    property var clearAll: function () {}
    property var refresh: function () {}

    implicitWidth: 396
    implicitHeight: content.implicitHeight + Theme.panelPadding * 2

    PanelBackground {
        anchors.fill: parent
    }

    Column {
        id: content
        anchors.top: parent.top
        anchors.topMargin: Theme.panelPadding
        anchors.left: parent.left
        anchors.leftMargin: Theme.panelPadding
        width: parent.width - Theme.panelPadding * 2
        spacing: 11

        Item {
            width: parent.width
            height: 18

            PanelHeader {
                width: parent.width - clearButton.width - 12
                title: "Clipboard"
                meta: root.entries.length + (root.entries.length === 1 ? " item" : " items")
            }

            Text {
                id: clearButton
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: root.entries.length > 0
                text: "Clear all"
                color: clearTouch.containsMouse ? Theme.primary : Theme.secondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs

                MouseArea {
                    id: clearTouch
                    anchors.fill: parent
                    anchors.margins: -5
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.clearAll()
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.08)
        }

        Flickable {
            id: list
            width: parent.width
            height: root.entries.length > 0
                    ? Math.min(listColumn.implicitHeight, 430) : 0
            contentWidth: width
            contentHeight: listColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            visible: root.entries.length > 0

            Column {
                id: listColumn
                width: list.width
                spacing: 4

                Repeater {
                    model: root.entries

                    delegate: Rectangle {
                        id: row
                        required property var modelData

                        width: listColumn.width
                        height: Math.max(40, rowText.implicitHeight + 16)
                        radius: 8
                        color: rowTouch.containsMouse
                               ? Theme.alpha(Theme.primary, 0.10)
                               : Theme.alpha(Theme.onSurface, 0.025)
                        border.width: 1
                        border.color: Theme.alpha(Theme.onSurface, 0.05)

                        Behavior on color {
                            ColorAnimation { duration: Theme.animFast }
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            visible: row.modelData.image
                            text: "\uf03e"
                            color: Theme.tertiary
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                        }

                        Text {
                            id: rowText
                            anchors.left: parent.left
                            anchors.leftMargin: row.modelData.image ? 30 : 10
                            anchors.right: deleteButton.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: row.modelData.preview
                            color: Theme.onSurface
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontMd
                        }

                        Text {
                            id: deleteButton
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            text: "\uf00d"
                            color: deleteTouch.containsMouse ? Theme.error : Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: 11

                            MouseArea {
                                id: deleteTouch
                                anchors.fill: parent
                                anchors.margins: -7
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.remove(row.modelData.id)
                            }
                        }

                        MouseArea {
                            id: rowTouch
                            anchors.fill: parent
                            anchors.rightMargin: 28
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.copy(row.modelData.id)
                        }
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: 110
            visible: root.entries.length === 0

            Column {
                anchors.centerIn: parent
                spacing: 8

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "\uf328"
                    color: Theme.alpha(Theme.onSurface, 0.16)
                    font.family: Theme.fontFamily
                    font.pixelSize: 28
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Nothing copied yet"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "cliphist keeps recent copies"
                    color: Theme.alpha(Theme.onSurfaceVariant, 0.6)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }
        }

        Item {
            width: parent.width
            height: 14
            visible: root.entries.length > 0

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 2
                text: "Click an item to copy it again"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }
        }
    }
}
