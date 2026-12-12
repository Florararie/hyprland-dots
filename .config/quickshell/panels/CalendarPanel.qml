import QtQuick
import Quickshell
import Quickshell.Io
import "../core"
import "../services"
import "../components"

Item {
    id: root

    property SettingsStore settings
    property bool active: false

    implicitWidth: 380
    implicitHeight: content.implicitHeight + Theme.panelPadding * 2

    // Fill the panel width with the grid instead of leaving wide side gaps.
    readonly property real cellWidth: Math.floor((content.width - 6 * 2) / 7)

    readonly property bool clock24h: settings ? settings.clock24h : false
    readonly property string dataScript: Quickshell.shellDir + "/scripts/calendar_helper.py"

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    readonly property var today: clock.date

    // First day of the month being displayed, and the day the user picked.
    property var viewDate: new Date(clock.date.getFullYear(), clock.date.getMonth(), 1)
    property var selectedDate: clock.date
    property bool initialized: false

    // Holidays: "yyyy-MM-dd" -> [name, ...]
    property var holidayMap: ({})
    property string holidayCountry: ""
    property string holidayError: ""
    property string holidayRequestKey: ""
    property var countries: [{ "value": "", "label": "Auto (system locale)" }]

    // Custom events, as returned by the helper.
    property var events: []
    property string eventsError: ""
    property string notice: ""

    property bool addingEvent: false
    property bool eventBusy: false
    property string draftError: ""

    readonly property string countryCode: {
        var configured = settings && settings.calendarCountry
                         ? settings.calendarCountry : "";
        if (configured !== "")
            return configured.toUpperCase();
        var detected = settings && settings.detectedCalendarCountry
                       ? settings.detectedCalendarCountry : "US";
        return detected.toUpperCase();
    }

    readonly property var cells: buildCells()

    readonly property var selectedHolidays: holidayMap[dateKey(selectedDate)] || []
    readonly property var selectedEvents: {
        var key = dateKey(selectedDate);
        var list = events.filter(function (event) {
            return eventFallsOn(event, key);
        });
        list.sort(function (a, b) {
            if (a.time !== b.time)
                return (a.time || "99:99").localeCompare(b.time || "99:99");
            return String(a.title).localeCompare(String(b.title));
        });
        return list;
    }

    onActiveChanged: {
        if (!active)
            return;
        if (!initialized) {
            initialized = true;
            selectedDate = clock.date;
            viewDate = new Date(clock.date.getFullYear(), clock.date.getMonth(), 1);
        }
        refreshAll();
    }

    onViewDateChanged: refreshHolidays()
    onCountryCodeChanged: {
        holidayMap = ({});
        holidayRequestKey = "";
        refreshHolidays();
    }

    function pad(number) {
        return number < 10 ? "0" + number : String(number);
    }

    function dateKey(date) {
        return date.getFullYear() + "-" + pad(date.getMonth() + 1) + "-"
               + pad(date.getDate());
    }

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

    // Yearly events match on month and day, so a birthday only has to be
    // entered once.
    function eventFallsOn(event, key) {
        if (!event || !event.date)
            return false;
        if (event.date === key)
            return true;
        return event.repeat === true
               && String(event.date).substring(5) === key.substring(5);
    }

    function hasEvents(date) {
        var key = dateKey(date);
        for (var i = 0; i < events.length; i++) {
            if (eventFallsOn(events[i], key))
                return true;
        }
        return false;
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
            var key = dateKey(date);
            result.push({
                "date": date,
                "day": date.getDate(),
                "inMonth": date.getMonth() === month,
                "today": sameDay(date, today),
                "selected": sameDay(date, selectedDate),
                "weekend": date.getDay() === 0 || date.getDay() === 6,
                "holiday": root.holidayMap[key] !== undefined,
                "hasEvents": root.hasEvents(date)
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
        addingEvent = false;
        draftError = "";
        if (date.getMonth() !== viewDate.getMonth()
            || date.getFullYear() !== viewDate.getFullYear()) {
            viewDate = new Date(date.getFullYear(), date.getMonth(), 1);
        }
    }

    function refreshAll() {
        refreshHolidays();
        loadCountries();
        loadEvents();
    }

    function loadCountries() {
        if (countriesProcess.running || countries.length > 1)
            return;
        countriesProcess.running = true;
    }

    function loadEvents() {
        if (!eventsProcess.running)
            eventsProcess.running = true;
    }

    function refreshHolidays() {
        var year = viewDate.getFullYear();
        var years = [year - 1, year, year + 1];
        var key = countryCode + ":" + years.join(",");
        if (key === holidayRequestKey && holidayError === "")
            return;
        holidayRequestKey = key;

        var command = ["python3", dataScript, "holidays", "--country", countryCode];
        for (var i = 0; i < years.length; i++)
            command.push("--year", String(years[i]));
        holidaysProcess.command = command;
        holidaysProcess.running = true;
    }

    function parseHolidays(text) {
        var parsed = null;
        try {
            parsed = JSON.parse(text);
        } catch (error) {
            parsed = null;
        }
        if (!parsed || parsed.error) {
            holidayError = parsed && parsed.error ? parsed.error
                                                  : "Could not load holidays";
            holidayMap = ({});
            return;
        }

        var map = {};
        holidayCountry = parsed.country || countryCode;
        holidayError = "";
        var entries = parsed.entries || [];
        for (var i = 0; i < entries.length; i++) {
            var entry = entries[i];
            if (!entry || !entry.date)
                continue;
            if (map[entry.date] === undefined)
                map[entry.date] = [];
            if (map[entry.date].indexOf(entry.name) < 0)
                map[entry.date].push(entry.name);
        }
        holidayMap = map;
    }

    function parseCountries(text) {
        try {
            var parsed = JSON.parse(text);
            if (parsed && Array.isArray(parsed.countries)) {
                countries = [{ "value": "", "label": "Auto (system locale)" }]
                            .concat(parsed.countries);
            }
        } catch (error) {
        }
    }

    function parseEvents(text) {
        try {
            var parsed = JSON.parse(text);
            if (parsed && parsed.error) {
                eventsError = parsed.error;
                return;
            }
            events = parsed && Array.isArray(parsed.events) ? parsed.events : [];
            eventsError = "";
        } catch (error) {
            eventsError = "Could not read saved events";
        }
    }

    function beginEvent() {
        addingEvent = true;
        draftError = "";
        Qt.callLater(function () { eventForm.focusTitle(); });
    }

    function cancelEvent() {
        addingEvent = false;
        draftError = "";
    }

    function saveEvent(title, time, notes, repeat) {
        if (eventBusy)
            return;
        var trimmed = String(title).trim();
        if (trimmed === "") {
            draftError = "Give the event a title";
            return;
        }
        draftError = "";
        eventBusy = true;
        var command = ["python3", dataScript, "add",
                       "--date", dateKey(selectedDate),
                       "--title", trimmed,
                       "--time", String(time).trim(),
                       "--notes", String(notes).trim()];
        if (repeat)
            command.push("--repeat");
        addProcess.command = command;
        addProcess.running = true;
    }

    function finishAdd(text) {
        eventBusy = false;
        var parsed = null;
        try {
            parsed = JSON.parse(text);
        } catch (error) {
            parsed = null;
        }
        if (!parsed || parsed.error) {
            draftError = parsed && parsed.error ? parsed.error : "Could not save the event";
            return;
        }
        addingEvent = false;
        draftError = "";
        notice = "Event added";
        noticeTimer.restart();
        loadEvents();
    }

    function deleteEvent(event) {
        if (eventBusy)
            return;
        eventBusy = true;
        deleteProcess.command = ["python3", dataScript, "delete", "--id", event.id];
        deleteProcess.running = true;
    }

    function finishDelete(text) {
        eventBusy = false;
        var parsed = null;
        try {
            parsed = JSON.parse(text);
        } catch (error) {
            parsed = null;
        }
        if (!parsed || parsed.error) {
            notice = parsed && parsed.error ? parsed.error : "Could not delete the event";
            return;
        }
        notice = "Event deleted";
        noticeTimer.restart();
        loadEvents();
    }

    Timer {
        id: noticeTimer
        interval: 4000
        onTriggered: root.notice = ""
    }

    Process {
        id: countriesProcess
        command: ["python3", root.dataScript, "countries"]
        stdout: StdioCollector {
            onStreamFinished: root.parseCountries(text)
        }
    }

    Process {
        id: holidaysProcess
        stdout: StdioCollector {
            onStreamFinished: root.parseHolidays(text)
        }
    }

    Process {
        id: eventsProcess
        command: ["python3", root.dataScript, "events"]
        stdout: StdioCollector {
            onStreamFinished: root.parseEvents(text)
        }
    }

    Process {
        id: addProcess
        stdout: StdioCollector {
            onStreamFinished: root.finishAdd(text)
        }
    }

    Process {
        id: deleteProcess
        stdout: StdioCollector {
            onStreamFinished: root.finishDelete(text)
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
        spacing: 11

        PanelHeader {
            width: parent.width
            title: "Calendar"
            meta: Qt.formatDateTime(clock.date, "yyyy") + " · " + root.countryCode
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
                font.pixelSize: Theme.fontSize(30)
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

        CalendarMonth {
            viewDate: root.viewDate
            cells: root.cells
            cellWidth: root.cellWidth
            onPreviousRequested: root.shiftMonth(-1)
            onNextRequested: root.shiftMonth(1)
            onTodayRequested: root.goToday()
            onDateSelected: function (date) { root.selectDate(date); }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.08)
        }

        CalendarDayDetails {
            selectedDate: root.selectedDate
            weekNumber: root.weekNumber(root.selectedDate)
            holidays: root.selectedHolidays
            events: root.selectedEvents
            holidayError: root.holidayError
            addingEvent: root.addingEvent
            onDeleteRequested: function (event) { root.deleteEvent(event); }
            onNewEventRequested: root.beginEvent()
        }

        CalendarEventForm {
            id: eventForm
            active: root.addingEvent
            selectedDate: root.selectedDate
            busy: root.eventBusy
            error: root.draftError
            onSaveRequested: function (title, time, notes, repeat) {
                root.saveEvent(title, time, notes, repeat);
            }
            onCancelRequested: root.cancelEvent()
        }

        Text {
            visible: root.notice !== ""
            width: parent.width
            text: root.notice
            color: Theme.success
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }

        Text {
            visible: root.eventsError !== ""
            width: parent.width
            text: root.eventsError
            color: Theme.error
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }
}
