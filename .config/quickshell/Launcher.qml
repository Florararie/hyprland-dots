import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "Calc.js" as Calc

PanelWindow {
    id: launcher

    required property ShellState state
    property SettingsStore settings

    property string query: ""
    property var results: []
    property int selected: 0

    // Launch counts persisted in Quickshell's data directory. Keyed by the
    // desktop entry id so renaming the displayed name does not reset it.
    property var usage: ({})
    readonly property string usagePath: Quickshell.dataDir + "/launcher-usage.json"

    function usageFor(entry) {
        if (!entry)
            return 0;
        var key = entry.id !== undefined && entry.id !== "" ? entry.id : entry.name;
        var count = launcher.usage[String(key)];
        return typeof count === "number" ? count : 0;
    }

    function recordUsage(entry) {
        if (!entry || entry.calc === true)
            return;
        var key = entry.id !== undefined && entry.id !== "" ? entry.id : entry.name;
        var next = {};
        for (var existing in launcher.usage)
            next[existing] = launcher.usage[existing];
        next[String(key)] = launcher.usageFor(entry) + 1;
        launcher.usage = next;
        usageWriter.path = launcher.usagePath;
        usageWriter.setText(JSON.stringify(next));
    }

    FileView {
        id: usageReader
        path: launcher.usagePath
        blockLoading: true
        watchChanges: false
        printErrors: false
        onLoaded: {
            var data = null;
            try {
                data = JSON.parse(text());
            } catch (error) {
                data = null;
            }
            launcher.usage = data && typeof data === "object" ? data : ({});
        }
    }

    FileView {
        id: usageWriter
        path: launcher.usagePath
        atomicWrites: true
        watchChanges: false
        printErrors: false
    }

    readonly property var targetScreen: {
        var screens = Quickshell.screens;
        var focused = Hyprland.focusedMonitor;
        if (focused) {
            for (var i = 0; i < screens.length; i++) {
                if (screens[i].name === focused.name)
                    return screens[i];
            }
        }
        return screens.length > 0 ? screens[0] : null;
    }

    screen: targetScreen
    visible: state.launcherOpen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    focusable: true
    aboveWindows: true

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-launcher"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    // Qt only reads the sizes listed in an icon theme's index.theme, so icons
    // that app installers drop into non-standard hicolor folders (such as
    // hicolor/900x900/apps) never resolve. Index those files ourselves.
    property var hicolorFiles: ({})

    Process {
        id: iconScan
        running: true
        command: ["sh", "-c",
            "find /usr/share/icons/hicolor \"$HOME/.local/share/icons/hicolor\" "
            + "\\( -type f -o -type l \\) "
            + "\\( -name '*.png' -o -name '*.svg' \\) 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                var map = {};
                var lines = text.split("\n");
                for (var i = 0; i < lines.length; i++) {
                    if (lines[i] === "")
                        continue;
                    var base = lines[i].substring(lines[i].lastIndexOf("/") + 1)
                               .replace(/\.(png|svg)$/i, "").toLowerCase();
                    if (!map[base])
                        map[base] = "file://" + lines[i];
                }
                launcher.hicolorFiles = map;
            }
        }
    }

    // Quickshell.iconPath(name, "") returns image://icon/<name> even when the
    // theme has no such icon, and that image provider paints the purple
    // "missing texture" placeholder. Check the theme first instead.
    function iconSource(entry) {
        if (!entry || !entry.icon)
            return "";
        var icon = entry.icon;
        if (icon.charAt(0) === "/")
            return "file://" + icon;
        if (icon.indexOf("image://") === 0)
            return icon;
        if (Quickshell.hasThemeIcon(icon))
            return Quickshell.iconPath(icon, true);
        var fallback = launcher.hicolorFiles[icon.toLowerCase()];
        return fallback ? fallback : "";
    }

    // Calculator rows are plain objects rather than DesktopEntry values, so
    // the delegate checks `calc` before touching entry fields.
    function calculatorRow() {
        if (!launcher.settings || !launcher.settings.launcherCalculator)
            return null;
        if (launcher.query.trim() === "" || !Calc.looksLikeExpression(launcher.query))
            return null;
        var result = Calc.evaluate(launcher.query);
        if (!result.ok)
            return null;
        return {
            "calc": true,
            "name": "= " + result.display,
            "display": result.display,
            "expression": launcher.query.trim().replace(/^=/, "").trim()
        };
    }

    function refresh() {
        var needle = query.trim().toLowerCase();
        var entries = DesktopEntries.applications.values;
        var matches = [];

        for (var i = 0; i < entries.length; i++) {
            var entry = entries[i];
            if (entry.noDisplay)
                continue;

            var name = entry.name ? entry.name.toLowerCase() : "";
            // Desktop ids and binary names are searchable too: many entries
            // (nwg-look -> "GTK Settings") are not named after their package.
            var id = entry.id ? entry.id.toLowerCase() : "";
            var binary = entry.command && entry.command.length > 0
                       ? String(entry.command[0]).split("/").pop().toLowerCase() : "";
            var haystack = name + " " + id + " " + binary + " "
                         + (entry.genericName ? entry.genericName.toLowerCase() : "") + " "
                         + (entry.comment ? entry.comment.toLowerCase() : "") + " "
                         + (entry.keywords ? entry.keywords.join(" ").toLowerCase() : "");

            if (needle !== "" && haystack.indexOf(needle) < 0)
                continue;

            var rank = 2;
            if (needle !== "") {
                if (name.indexOf(needle) === 0)
                    rank = 0;
                else if (name.indexOf(needle) >= 0)
                    rank = 1;
            }

            matches.push({ "entry": entry, "rank": rank, "name": name });
        }

        var rankByUsage = launcher.settings && launcher.settings.launcherUsageRanking;
        matches.sort(function (a, b) {
            if (rankByUsage) {
                var usedA = launcher.usageFor(a.entry);
                var usedB = launcher.usageFor(b.entry);
                if (usedA !== usedB)
                    return usedB - usedA;
            }
            if (a.rank !== b.rank)
                return a.rank - b.rank;
            return a.name.localeCompare(b.name);
        });

        var mapped = matches.map(function (match) {
            return match.entry;
        });
        var calc = launcher.calculatorRow();
        if (calc !== null)
            mapped.unshift(calc);

        results = mapped;
        selected = 0;
        if (resultsList)
            resultsList.positionViewAtBeginning();
    }

    function move(delta) {
        if (results.length === 0)
            return;
        selected = (selected + delta + results.length) % results.length;
        if (resultsList)
            resultsList.positionViewAtIndex(selected, ListView.Contain);
    }

    function activate(entry) {
        if (!entry)
            return;

        // Calculator results are useful as a value, not as a program: copy it.
        if (entry.calc === true) {
            Quickshell.clipboardText = entry.display;
            state.launcherOpen = false;
            return;
        }

        var command = entry.command;
        if (!command || command.length === 0)
            return;

        if (entry.runInTerminal)
            command = settings.terminalCommand().concat(["-e"], command);

        Quickshell.execDetached(command);
        recordUsage(entry);
        state.launcherOpen = false;
    }

    function activateSelected() {
        if (results.length > 0)
            activate(results[selected]);
    }

    IpcHandler {
        target: "launcher"

        function toggle() {
            launcher.state.launcherOpen = !launcher.state.launcherOpen;
        }
    }

    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() {
            if (launcher.visible)
                launcher.refresh();
        }
    }

    onVisibleChanged: {
        if (visible) {
            queryInput.text = "";
            query = "";
            refresh();
            selected = 0;
            Qt.callLater(function () { queryInput.forceActiveFocus(); });
        }
    }

    MenuBackdrop {
        anchors.fill: parent
        settings: launcher.settings
        onDismissed: launcher.state.launcherOpen = false
    }

    Rectangle {
        id: card
        width: launcher.settings ? launcher.settings.launcherWidth : 640
        height: cardColumn.implicitHeight + 24
        anchors.centerIn: parent
        radius: 18
        color: Theme.alpha(Theme.background, 0.98)
        border.width: 1
        border.color: Theme.alpha(Theme.primary, 0.34)

        opacity: launcher.visible ? 1 : 0
        scale: launcher.visible ? 1 : 0.96
        Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.animNormal
                easing.type: Easing.OutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        Column {
            id: cardColumn
            anchors.top: parent.top
            anchors.topMargin: 12
            anchors.left: parent.left
            anchors.leftMargin: 12
            width: parent.width - 24
            spacing: 10

            Rectangle {
                width: parent.width
                height: 50
                radius: 12
                color: Theme.alpha(Theme.surfaceContainer, 0.9)
                border.width: 2
                border.color: Theme.alpha(Theme.secondary, 0.55)

                Text {
                    id: searchIcon
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\uf002"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                }

                TextInput {
                    id: queryInput
                    anchors.left: searchIcon.right
                    anchors.leftMargin: 12
                    anchors.right: escHint.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.onSurface
                    selectionColor: Theme.secondary
                    selectedTextColor: Theme.background
                    font.family: Theme.fontFamily
                    font.pixelSize: 15
                    clip: true
                    onTextChanged: {
                        launcher.query = text;
                        launcher.refresh();
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: queryInput.text === ""
                        text: "Search applications…"
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: 15
                    }

                    Keys.onPressed: function (event) {
                        if (event.key === Qt.Key_Escape) {
                            launcher.state.launcherOpen = false;
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Down) {
                            launcher.move(1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up) {
                            launcher.move(-1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Return
                                   || event.key === Qt.Key_Enter) {
                            launcher.activateSelected();
                            event.accepted = true;
                        }
                    }
                }

                Text {
                    id: escHint
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: "ESC"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.letterSpacing: 0.8
                }
            }

            ListView {
                id: resultsList
                width: parent.width
                height: Math.min(contentHeight, 420)
                visible: launcher.results.length > 0
                clip: true
                model: launcher.results
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                currentIndex: launcher.selected

                delegate: Item {
                    id: resultRow
                    required property var modelData
                    required property int index

                    readonly property bool isSelected: launcher.selected === index

                    width: resultsList.width
                    height: 46

                    Rectangle {
                        anchors.fill: parent
                        radius: 10
                        color: resultRow.isSelected
                               ? Theme.alpha(Theme.primary, 0.14)
                               : resultTouch.containsMouse
                                 ? Theme.alpha(Theme.onSurface, 0.05)
                                 : "transparent"

                        Behavior on color {
                            ColorAnimation { duration: Theme.animFast }
                        }
                    }

                    Image {
                        id: resultIcon
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 24
                        height: 24
                        sourceSize.width: 24
                        sourceSize.height: 24
                        fillMode: Image.PreserveAspectFit
                        source: resultRow.modelData.calc === true
                                ? "" : launcher.iconSource(resultRow.modelData)
                    }

                    Text {
                        // Center the fallback glyph in the icon slot instead of
                        // hugging the row's left margin.
                        anchors.horizontalCenter: resultIcon.horizontalCenter
                        anchors.verticalCenter: resultIcon.verticalCenter
                        visible: resultIcon.status !== Image.Ready
                        text: resultRow.modelData.calc === true ? "\uf1ec" : "\uf15b"
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: 16
                    }

                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: 48
                        anchors.right: resultHint.left
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Text {
                            width: parent.width
                            text: resultRow.modelData.name
                            color: Theme.onSurface
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontMd
                            font.weight: Font.Medium
                        }

                        Text {
                            width: parent.width
                            visible: resultRow.modelData.calc === true
                                     || resultRow.modelData.genericName !== ""
                                     || resultRow.modelData.comment !== ""
                            text: resultRow.modelData.calc === true
                                  ? resultRow.modelData.expression + "  ·  copied on Enter"
                                  : (resultRow.modelData.genericName !== ""
                                     ? resultRow.modelData.genericName
                                     : resultRow.modelData.comment)
                            color: Theme.outlineVariant
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                        }
                    }

                    Text {
                        id: resultHint
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        visible: resultRow.isSelected
                        text: "↵"
                        color: Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    // Hover only tints the row: moving the pointer over the
                    // list must never steal the keyboard selection. A click
                    // both selects and launches the row.
                    MouseArea {
                        id: resultTouch
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            launcher.selected = resultRow.index;
                            launcher.activate(resultRow.modelData);
                        }
                    }
                }
            }

            Item {
                width: parent.width
                height: 16

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 2
                    text: launcher.results.length === 0
                          ? "No matches"
                          : launcher.results.length + " results"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 2
                    text: "↑↓ navigate   ↵ launch"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }
        }
    }
}
