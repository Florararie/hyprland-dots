import QtQuick
import Quickshell

Item {
    id: root

    property SettingsStore settings

    implicitWidth: 340
    implicitHeight: content.implicitHeight + Theme.panelPadding * 2

    readonly property bool clock24h: settings ? settings.clock24h : false

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    readonly property var today: clock.date

    // First day of the month being displayed, and the day the user picked.
    property var viewDate: new Date(clock.date.getFullYear(), clock.date.getMonth(), 1)
    property var selectedDate: clock.date

    readonly property var cells: buildCells()

    function sameDay(a, b) {
        return a && b && a.getFullYear() === b.getFullYear()
               && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    function weekNumber(date) {
        var target = new Date(date.valueOf());
        var dayNr = (date.getDay() + 6) % 7;
        target.setDate(target.getDate() - dayNr + 3);
        var firstThursday = target.valueOf();
        target.setMonth(0, 1);
        if (target.getDay() !== 4)
            target.setMonth(0, 1 + ((4 - target.getDay()) + 7) % 7);
        return 1 + Math.ceil((firstThursday - target) / 604800000);
    }

    function buildCells() {
        var year = viewDate.getFullYear();
        var month = viewDate.getMonth();
        // Sunday-first grid, including the tail of the previous month and the
        // start of the next one so the box is always complete.
        var offset = new Date(year, month, 1).getDay();
        var result = [];

        for (var i = 0; i < 42; i++) {
            var date = new Date(year, month, 1 - offset + i);
            result.push({
                "date": date,
                "day": date.getDate(),
                "inMonth": date.getMonth() === month,
                "today": sameDay(date, today),
                "selected": sameDay(date, selectedDate),
                "weekend": date.getDay() === 0 || date.getDay() === 6
            });
        }
        return result;
    }

    function shiftMonth(delta) {
        viewDate = new Date(viewDate.getFullYear(), viewDate.getMonth() + delta, 1);
    }

    function goToday() {
        var now = clock.date;
        viewDate = new Date(now.getFullYear(), now.getMonth(), 1);
        selectedDate = now;
    }

    function selectDate(date) {
        selectedDate = date;
        if (date.getMonth() !== viewDate.getMonth()
            || date.getFullYear() !== viewDate.getFullYear()) {
            viewDate = new Date(date.getFullYear(), date.getMonth(), 1);
        }
    }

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
        spacing: 13

        PanelHeader {
            width: parent.width
            title: "Calendar"
            meta: Qt.formatDateTime(clock.date, "yyyy")
        }

        Item {
            width: parent.width
            height: 40

            Text {
                id: bigTime
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                text: Qt.formatDateTime(clock.date, root.clock24h
                                        ? "HH:mm:ss" : "h:mm:ss AP")
                color: Theme.onSurface
                font.family: Theme.fontFamily
                font.pixelSize: 30
                font.weight: Font.Light
            }

            Text {
                anchors.left: bigTime.right
                anchors.leftMargin: 6
                anchors.baseline: bigTime.baseline
                text: root.clock24h ? "24H" : "12H"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.letterSpacing: 1
                font.weight: Font.DemiBold
            }

            Text {
                anchors.right: parent.right
                anchors.baseline: bigTime.baseline
                text: Qt.formatDateTime(clock.date, "dddd")
                color: Theme.secondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                font.weight: Font.Medium
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.08)
        }

        // Month switcher --------------------------------------------------
        Item {
            width: parent.width
            height: 28

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(root.viewDate, "MMMM yyyy")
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
                                root.goToday();
                            else if (monthButton.glyph === "\uf104")
                                root.shiftMonth(-1);
                            else
                                root.shiftMonth(1);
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
                        width: 38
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
                model: root.cells

                delegate: Item {
                    id: cell
                    required property var modelData

                    width: 38
                    height: 34

                    Rectangle {
                        anchors.centerIn: parent
                        width: 30
                        height: 30
                        radius: 8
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
                        text: cell.modelData.day
                        color: cell.modelData.today
                               ? Theme.background
                               : cell.modelData.inMonth
                                 ? (cell.modelData.weekend ? Theme.onSurfaceVariant : Theme.onSurface)
                                 : Theme.outlineVariant
                        opacity: cell.modelData.inMonth ? 1 : 0.55
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontMd
                        font.weight: cell.modelData.today ? Font.DemiBold : Font.Normal
                    }

                    MouseArea {
                        id: cellTouch
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.selectDate(cell.modelData.date)
                    }
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.08)
        }

        Item {
            width: parent.width
            height: 16

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Week " + root.weekNumber(root.selectedDate)
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(root.selectedDate, "ddd d MMM yyyy")
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.Medium
            }
        }
    }
}
