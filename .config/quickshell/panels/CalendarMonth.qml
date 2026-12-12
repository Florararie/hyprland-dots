import QtQuick
import "../core"

// Month switcher, weekday header and the six-week day grid.
Column {
    id: month

    property var viewDate: new Date()
    property var cells: []
    property real cellWidth: 40

    signal previousRequested()
    signal nextRequested()
    signal todayRequested()
    signal dateSelected(var date)

    width: parent ? parent.width : 0
    spacing: 11

    // Month switcher --------------------------------------------------
    Item {
        width: parent.width
        height: 28

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(month.viewDate, "MMMM yyyy")
            color: Theme.onSurface
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.weight: Font.DemiBold
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            component MonthButton: Rectangle {
                id: monthButton
                property string glyph: ""
                property bool wide: false
                property bool hovered: false

                width: wide ? 46 : 24
                height: 24
                radius: 6
                color: hovered ? Theme.alpha(Theme.onSurface, 0.08) : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: monthButton.glyph
                    color: monthButton.hovered ? Theme.onSurface : Theme.onSurfaceVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: monthButton.wide ? Theme.fontXs : 11
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: monthButton.hovered = true
                    onExited: monthButton.hovered = false
                    onClicked: {
                        if (monthButton.wide)
                            month.todayRequested();
                        else if (monthButton.glyph === "\uf104")
                            month.previousRequested();
                        else
                            month.nextRequested();
                    }
                }
            }

            MonthButton {
                glyph: "Today"
                wide: true
            }

            MonthButton {
                glyph: "\uf104"
            }

            MonthButton {
                glyph: "\uf105"
            }
        }
    }

    Item {
        width: parent.width
        height: weekdayRow.height

        Row {
            id: weekdayRow
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 2

            Repeater {
                model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
                delegate: Text {
                    required property var modelData
                    width: month.cellWidth
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.weight: Font.DemiBold
                }
            }
        }
    }

    Grid {
        anchors.horizontalCenter: parent.horizontalCenter
        columns: 7
        rows: 6
        columnSpacing: 2
        rowSpacing: 2

        Repeater {
            model: month.cells

            delegate: Item {
                id: cell
                required property var modelData

                width: month.cellWidth
                height: 40

                Rectangle {
                    anchors.centerIn: parent
                    width: 34
                    height: 34
                    radius: 9
                    color: cell.modelData.today
                           ? Theme.primary
                           : cell.modelData.selected
                             ? Theme.alpha(Theme.secondary, 0.22)
                             : cellTouch.containsMouse
                               ? Theme.alpha(Theme.onSurface, 0.07)
                               : "transparent"
                    border.width: cell.modelData.selected && !cell.modelData.today ? 1 : 0
                    border.color: Theme.alpha(Theme.secondary, 0.55)

                    Behavior on color {
                        ColorAnimation { duration: Theme.animFast }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -2
                    text: cell.modelData.day
                    color: cell.modelData.today
                           ? Theme.background
                           : cell.modelData.inMonth
                             ? (cell.modelData.weekend ? Theme.onSurfaceVariant : Theme.onSurface)
                             : Theme.outlineVariant
                    opacity: cell.modelData.inMonth ? 1 : 0.55
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(14)
                    font.weight: cell.modelData.today ? Font.DemiBold : Font.Normal
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    spacing: 2

                    Rectangle {
                        visible: cell.modelData.holiday
                        width: 3
                        height: 3
                        radius: 1.5
                        color: cell.modelData.today ? Theme.background : Theme.secondary
                    }

                    Rectangle {
                        visible: cell.modelData.hasEvents
                        width: 3
                        height: 3
                        radius: 1.5
                        color: cell.modelData.today ? Theme.background : Theme.primary
                    }
                }

                MouseArea {
                    id: cellTouch
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: month.dateSelected(cell.modelData.date)
                }
            }
        }
    }
}
