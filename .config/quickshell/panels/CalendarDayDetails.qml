import QtQuick
import "../core"

// Week label, holiday list, saved events and the "New event" entry point.
Column {
    id: details

    property date selectedDate: new Date()
    property int weekNumber: 0
    property var holidays: []
    property var events: []
    property string holidayError: ""
    property bool addingEvent: false

    signal deleteRequested(var event)
    signal newEventRequested()

    width: parent ? parent.width : 0
    spacing: 11

    function holidayGlyph(name) {
        var lower = String(name).toLowerCase();
        if (lower.indexOf("christmas") >= 0)
            return "\uf1bb";
        if (lower.indexOf("valentine") >= 0)
            return "\uf004";
        if (lower.indexOf("halloween") >= 0)
            return "\uf186";
        return "\uf005";
    }

    // Selected day ----------------------------------------------------
    Item {
        width: parent.width
        height: 16

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Week " + details.weekNumber
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }

        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(details.selectedDate, "ddd d MMM yyyy")
            color: Theme.primary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            font.weight: Font.Medium
        }
    }

    Text {
        visible: details.holidays.length > 0
        width: parent.width
        text: "HOLIDAY"
        color: Theme.outlineVariant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
        font.weight: Font.DemiBold
        font.letterSpacing: 1
    }

    Column {
        visible: details.holidays.length > 0
        width: parent.width
        spacing: 3

        Repeater {
            model: details.holidays

            delegate: Item {
                required property var modelData
                width: content.width
                height: 16

                Text {
                    id: holidayIcon
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: details.holidayGlyph(modelData)
                    color: Theme.secondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(10)
                }

                Text {
                    anchors.left: holidayIcon.right
                    anchors.leftMargin: 7
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData
                    color: Theme.onSurfaceVariant
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                }
            }
        }
    }

    Text {
        visible: details.events.length > 0
        width: parent.width
        text: "EVENTS"
        color: Theme.outlineVariant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
        font.weight: Font.DemiBold
        font.letterSpacing: 1
    }

    Repeater {
        model: details.events

        delegate: Item {
            id: eventRow
            required property var modelData

            width: content.width
            height: modelData.notes !== "" ? 34 : 24

            Text {
                id: eventTime
                visible: eventRow.modelData.time !== ""
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.topMargin: 3
                width: 36
                text: eventRow.modelData.time
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.Medium
            }

            Column {
                anchors.left: eventTime.visible ? eventTime.right : parent.left
                anchors.leftMargin: eventTime.visible ? 6 : 0
                anchors.right: deleteAction.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                                        Text {
                        width: parent.width
                        text: (eventRow.modelData.repeat === true ? "\uf01e  " : "")
                              + eventRow.modelData.title
                        color: Theme.onSurface
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                }

                Text {
                    visible: eventRow.modelData.notes !== ""
                    width: parent.width
                    text: eventRow.modelData.notes
                    color: Theme.outlineVariant
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }

            Rectangle {
                id: deleteAction
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 22
                height: 22
                radius: 6
                color: deleteTouch.containsMouse
                       ? Theme.alpha(Theme.error, 0.16)
                       : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "\uf1f8"
                    color: deleteTouch.containsMouse ? Theme.error : Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(10)
                }

                MouseArea {
                    id: deleteTouch
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: details.deleteRequested(eventRow.modelData)
                }
            }
        }
    }

    Text {
        visible: details.holidays.length === 0 && details.events.length === 0
        width: parent.width
        text: details.holidayError !== "" ? details.holidayError : "Nothing scheduled"
        color: Theme.outlineVariant
        wrapMode: Text.WordWrap
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
    }

    // Add event ------------------------------------------------------
    Text {
        visible: !details.addingEvent
        text: "\uf067  New event"
        color: Theme.secondary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSm

        MouseArea {
            anchors.fill: parent
            anchors.margins: -5
            cursorShape: Qt.PointingHandCursor
            onClicked: details.newEventRequested()
        }
    }
}
