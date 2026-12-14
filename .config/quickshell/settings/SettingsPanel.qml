import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../core/SettingsCatalog.js" as Catalog
import "../core"
import "../services"
import "../bar"
import "../components"

PanelWindow {
    id: panel

    required property SettingsStore settings
    property var secrets: null
    required property ShellState state
    // Live inbox used by the notification app picker.
    property var notificationService: null

    property string page: "appearance"
    // Non-empty replaces the page body with flat catalog results.
    property string query: ""
    // Colour key whose picker is expanded, empty when all rows are collapsed.
    property string pickerKey: ""

    // Deep-link state. Rows register themselves by catalog key so a launcher
    // result can scroll to the exact row and flash it.
    property var rowIndex: ({})
    property string pendingKey: ""
    property var highlightRow: null
    // Transient footer note (export path, section reset).
    property string statusMessage: ""

    // Dropdown state. SettingsSelect asks the panel to draw its list here,
    // above the card, so it cannot end up under the page content and an
    // outside click dismisses only the list.
    property var selectItem: null
    property var selectOptions: []
    property real selectX: 0
    property real selectY: 0
    property real selectWidth: 190
    property real selectHeight: 34

    readonly property var pageMeta: Catalog.page(page)
    readonly property bool searching: query !== ""

    // Palette rows follow the Material 3 keys in Theme, so the picker, theme
    // files and Matugen output all speak the same names.
    readonly property var colorEntries: {
        var entries = [];
        for (var i = 0; i < Theme.colorKeys.length; i++) {
            var key = Theme.colorKeys[i];
            entries.push({ "key": key, "label": Theme.colorLabels[key] });
        }
        return entries;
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
    visible: state.settingsOpen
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
    WlrLayershell.namespace: "quickshell-settings"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function close() {
        panel.state.settingsOpen = false;
    }

    function colorLabel(key) {
        for (var i = 0; i < colorEntries.length; i++) {
            if (colorEntries[i].key === key)
                return colorEntries[i].label;
        }
        return key;
    }

    function openSelect(item) {
        if (!item || item.options.length === 0)
            return;
        cancelPicker();
        selectItem = item;
        selectOptions = item.options;
        selectWidth = Math.max(item.width, 220);
        selectHeight = Math.min(item.options.length, 9) * 28 + 12;

        var point = item.mapToItem(selectOverlay, 0, item.height + 6);
        selectX = Math.min(Math.max(10, point.x + item.width - selectWidth),
                           panel.width - selectWidth - 10);
        selectY = point.y;
        // Flip above the control when the list would leave the screen.
        if (selectY + selectHeight > panel.height - 10) {
            var above = item.mapToItem(selectOverlay, 0, 0).y;
            selectY = Math.max(10, above - selectHeight - 6);
        }
    }

    function chooseSelect(value) {
        var item = selectItem;
        closeSelect();
        if (item)
            item.choose(value);
    }

    function closeSelect() {
        selectItem = null;
        selectOptions = [];
    }

    function openPicker(key) {
        if (pickerKey !== "" && pickerKey !== key)
            cancelPicker();
        pickerKey = key;
    }

    // Leaving the colour window without pressing Done drops the live preview
    // and restores whatever the palette held before it opened.
    function cancelPicker() {
        if (pickerKey === "")
            return;
        if (colorDialog)
            colorDialog.cancel();
        pickerKey = "";
        if (keyCatcher)
            keyCatcher.forceActiveFocus();
    }

    // Done is the explicit confirmation: the previewed colour is kept.
    function applyPicker() {
        if (pickerKey === "")
            return;
        if (colorDialog)
            colorDialog.commit();
        pickerKey = "";
        if (keyCatcher)
            keyCatcher.forceActiveFocus();
    }

    onQueryChanged: if (searchInput && searchInput.text !== query)
                        searchInput.text = query

    onPageChanged: {
        query = "";
        cancelPicker();
        closeSelect();
        rowIndex = ({});
        if (scroller)
            scroller.contentY = 0;
    }

    function clearSearch() {
        query = "";
        if (keyCatcher)
            keyCatcher.forceActiveFocus();
    }

    // Return keyboard shortcuts and scrolling to the window after a field is
    // done with focus.
    function focusKeys() {
        if (keyCatcher)
            keyCatcher.forceActiveFocus();
    }

    // Deep links ---------------------------------------------------------
    // A key can have more than one row while search results are on screen,
    // so each key keeps a list and the first visible row wins.
    function registerRow(key, item) {
        if (!key)
            return;
        var list = panel.rowIndex[key];
        if (!list) {
            panel.rowIndex[key] = [item];
            return;
        }
        if (list.indexOf(item) < 0)
            list.push(item);
    }

    function unregisterRow(key, item) {
        var list = key ? panel.rowIndex[key] : null;
        if (!list)
            return;
        var at = list.indexOf(item);
        if (at >= 0)
            list.splice(at, 1);
        if (list.length === 0)
            delete panel.rowIndex[key];
    }

    // Open the settings window on one catalog key. The row may not exist yet
    // (page switch, loader completion), so a short poll waits for it.
    function deepLink(pageId, key) {
        if (!Catalog.page(pageId))
            return false;
        pendingKey = String(key || "");
        deepLinkAttempts = 0;
        if (page !== pageId) {
            page = pageId;
        } else {
            query = "";
            cancelPicker();
            closeSelect();
            if (scroller)
                scroller.contentY = 0;
        }
        if (pendingKey === "")
            return true;
        deepLinkPoll.restart();
        Qt.callLater(tryDeepLink);
        return true;
    }

    function deepLinkAndOpen(pageId, key) {
        if (!Catalog.page(pageId))
            return false;
        state.settingsOpen = true;
        return deepLink(pageId, key);
    }

    property int deepLinkAttempts: 0

    function tryDeepLink() {
        if (pendingKey === "")
            return true;
        var list = panel.rowIndex[pendingKey];
        if (!list)
            return false;
        var row = null;
        for (var i = 0; i < list.length; i++) {
            if (list[i].visible) {
                row = list[i];
                break;
            }
        }
        if (!row)
            return false;
        deepLinkPoll.stop();
        pendingKey = "";
        revealItem(row);
        if (highlightRow && highlightRow !== row)
            highlightRow.highlighted = false;
        highlightRow = row;
        row.highlighted = true;
        highlightTimer.restart();
        return true;
    }

    // Section actions ----------------------------------------------------
    function sectionKeys(items) {
        var keys = [];
        for (var i = 0; i < items.length; i++) {
            if (!Catalog.isSecret(items[i].key))
                keys.push(items[i].key);
        }
        return keys;
    }

    function resetSection(title, items) {
        if (settings.resetKeys(sectionKeys(items)))
            note("Reset \"" + title + "\" to defaults");
    }

    function exportSection(pageId, title, items) {
        var values = {};
        for (var i = 0; i < items.length; i++) {
            var key = items[i].key;
            if (!Catalog.isSecret(key))
                values[key] = settings[key];
        }
        var slug = String(pageId) + "-" + String(title).toLowerCase()
                .replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "");
        var path = Quickshell.dataDir + "/settings-" + slug + ".json";
        exportFile.path = path;
        exportFile.setText(JSON.stringify({
            "page": pageId,
            "section": title,
            "exported": new Date().toISOString(),
            "values": values
        }, null, 2));
        note("Exported to " + path);
    }

    function note(message) {
        statusMessage = message;
        statusTimer.restart();
    }

    // Scroll just enough for an expanding row to stay above the footer.
    function revealItem(item) {
        if (!item || !scroller)
            return;
        var point = item.mapToItem(contentColumn, 0, 0);
        var top = point.y;
        var bottom = top + item.height;
        var target = scroller.contentY;
        if (bottom > scroller.contentY + scroller.height - 24)
            target = bottom - scroller.height + 24;
        else if (top < scroller.contentY)
            target = top;
        scroller.contentY = Theme.clamp(target, 0,
                                        Math.max(0, scroller.contentHeight
                                                    - scroller.height));
    }

    onVisibleChanged: {
        if (!visible) {
            cancelPicker();
            closeSelect();
        } else if (keyCatcher) {
            keyCatcher.forceActiveFocus();
            if (scroller)
                scroller.contentY = 0;
        }
    }

    Timer {
        id: deepLinkPoll
        interval: 40
        repeat: true
        onTriggered: {
            panel.deepLinkAttempts++;
            if (panel.tryDeepLink() || panel.deepLinkAttempts > 40)
                stop();
        }
    }

    Timer {
        id: highlightTimer
        interval: 2600
        onTriggered: {
            if (panel.highlightRow)
                panel.highlightRow.highlighted = false;
            panel.highlightRow = null;
        }
    }

    Timer {
        id: statusTimer
        interval: 5000
        onTriggered: panel.statusMessage = ""
    }

    FileView {
        id: exportFile
        path: ""
        atomicWrites: true
        watchChanges: false
        printErrors: false
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: {
            if (panel.selectItem !== null)
                panel.closeSelect();
            else if (panel.pickerKey !== "")
                panel.cancelPicker();
            else if (panel.query !== "")
                panel.clearSearch();
            else
                panel.close();
        }
        Keys.onPressed: function (event) {
            if (event.key === Qt.Key_F
                    && (event.modifiers & Qt.ControlModifier)) {
                searchInput.forceActiveFocus();
                event.accepted = true;
                return;
            }
            // Keyboard scrolling keeps the window usable when the wheel is
            // unavailable or the user prefers the keyboard.
            var maxY = Math.max(0, scroller.contentHeight - scroller.height);
            if (event.key === Qt.Key_PageDown || event.key === Qt.Key_Down) {
                scroller.contentY = Theme.clamp(scroller.contentY
                                                + (event.key === Qt.Key_Down
                                                   ? 48 : scroller.height * 0.8),
                                                0, maxY);
                event.accepted = true;
            } else if (event.key === Qt.Key_PageUp || event.key === Qt.Key_Up) {
                scroller.contentY = Theme.clamp(scroller.contentY
                                                - (event.key === Qt.Key_Up
                                                   ? 48 : scroller.height * 0.8),
                                                0, maxY);
                event.accepted = true;
            } else if (event.key === Qt.Key_Home) {
                scroller.contentY = 0;
                event.accepted = true;
            } else if (event.key === Qt.Key_End) {
                scroller.contentY = maxY;
                event.accepted = true;
            }
        }
    }

    MenuBackdrop {
        anchors.fill: parent
        settings: panel.settings
        dimColor: Theme.alpha("#000000", 0.5)
        onDismissed: panel.close()
    }

    Rectangle {
        id: card
        width: Math.min(1120, panel.width - 140)
        height: Math.min(840, panel.height - 120)
        anchors.centerIn: parent
        radius: 22
        color: Theme.alpha(Theme.background, 0.99)
        border.width: 1
        border.color: Theme.alpha(Theme.primary, 0.28)

        opacity: panel.visible ? 1 : 0
        scale: panel.visible ? 1 : 0.98
        Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.animNormal
                easing.type: Easing.OutCubic
            }
        }

        // Hairline highlight along the top edge.
        Rectangle {
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.topMargin: 1
            width: Math.max(0, parent.width - 120)
            height: 1
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Theme.alpha(Theme.primary, 0.55) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        // Header ----------------------------------------------------------
        Item {
            id: header
            anchors.top: parent.top
            anchors.topMargin: 18
            anchors.left: parent.left
            anchors.leftMargin: 26
            anchors.right: parent.right
            anchors.rightMargin: 22
            height: 42

            Rectangle {
                id: mark
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 34
                height: 34
                radius: 10
                color: Theme.alpha(Theme.primary, 0.14)
                border.width: 1
                border.color: Theme.alpha(Theme.primary, 0.32)

                Text {
                    anchors.centerIn: parent
                    text: "\uf1fc"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(15)
                }
            }

            Column {
                anchors.left: mark.right
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Text {
                    text: "Settings"
                    color: Theme.onSurface
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(16)
                    font.weight: Font.DemiBold
                }

                Text {
                    text: "Flory shell · changes save automatically"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.uiHint
                }
            }

            BarButton {
                id: closeButton
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                label: "✕"
                labelSize: 12
                horizontalPadding: 9
                accessibleName: "Close settings"
                onClicked: panel.close()
            }

            Rectangle {
                id: searchBox
                anchors.right: closeButton.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 300
                height: 34
                radius: 10
                color: Theme.alpha(Theme.surfaceContainer, 0.9)
                border.width: 1
                border.color: searchInput.activeFocus
                              ? Theme.alpha(Theme.secondary, 0.6)
                              : Theme.alpha(Theme.onSurface, 0.08)

                Text {
                    id: searchIcon
                    anchors.left: parent.left
                    anchors.leftMargin: 11
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\uf002"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(11)
                }

                TextInput {
                    id: searchInput
                    anchors.left: searchIcon.right
                    anchors.leftMargin: 8
                    anchors.right: parent.right
                    anchors.rightMargin: 42
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.onSurface
                    selectionColor: Theme.secondary
                    selectedTextColor: Theme.background
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.uiBody
                    clip: true
                    onTextChanged: panel.query = text

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: searchInput.text === ""
                        text: "Search settings…"
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.uiBody
                    }

                    Keys.onEscapePressed: {
                        if (searchInput.text !== "")
                            panel.clearSearch();
                        else
                            keyCatcher.forceActiveFocus();
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 9
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchInput.text === ""
                    text: "Ctrl F"
                    color: Theme.alpha(Theme.outlineVariant, 0.75)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(9)
                }
            }
        }

        Rectangle {
            id: headerRule
            anchors.top: header.bottom
            anchors.topMargin: 16
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 26
            anchors.rightMargin: 26
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.06)
        }

        // Sidebar --------------------------------------------------------
        SettingsSidebar {
            id: sidebar
            panelRef: panel
            anchors.top: headerRule.bottom
            anchors.topMargin: 14
            anchors.left: parent.left
            anchors.leftMargin: 26
        }

        // Hairline between navigation and the page body.
        Rectangle {
            anchors.top: headerRule.bottom
            anchors.topMargin: 12
            anchors.bottom: footer.top
            anchors.bottomMargin: 12
            anchors.left: sidebar.right
            anchors.leftMargin: 14
            width: 1
            color: Theme.alpha(Theme.onSurface, 0.05)
        }

        // Page header ----------------------------------------------------
        Item {
            id: pageHeader
            anchors.top: headerRule.bottom
            anchors.topMargin: 10
            anchors.left: sidebar.right
            anchors.leftMargin: 28
            anchors.right: parent.right
            anchors.rightMargin: 38
            // Grows with the text-scale setting: a fixed height let the
            // description run into the first section at 160%.
            height: pageTitle.implicitHeight + pageDescription.implicitHeight + 12
            visible: !panel.searching

            Text {
                id: pageTitle
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.topMargin: 4
                text: panel.pageMeta ? panel.pageMeta.label : "Settings"
                color: Theme.onSurface
                font.family: Theme.fontFamily
                font.pixelSize: Theme.uiTitle
                font.weight: Font.DemiBold
            }

            Text {
                id: pageDescription
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: pageTitle.bottom
                anchors.topMargin: 3
                text: panel.pageMeta ? panel.pageMeta.description : ""
                color: Theme.outlineVariant
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.uiBody
            }
        }

        // Content --------------------------------------------------------
        Flickable {
            id: scroller
            anchors.top: panel.searching ? headerRule.bottom : pageHeader.bottom
            anchors.topMargin: panel.searching ? 16 : 2
            anchors.left: sidebar.right
            anchors.leftMargin: 28
            anchors.right: parent.right
            anchors.rightMargin: 26
            anchors.bottom: footer.top
            anchors.bottomMargin: 12
            clip: true
            contentWidth: width
            contentHeight: contentColumn.implicitHeight + 8
            boundsBehavior: Flickable.StopAtBounds
            // Wheel scrolling only. Click-dragging is reserved for the layout
            // editor; otherwise a drag scrolls the page instead of a module.
            interactive: false

            Column {
                id: contentColumn
                width: scroller.width - 16
                spacing: 14

                SettingsDiagnostics {
                    width: parent.width
                    settings: panel.settings
                }

                SettingsSearchResults {
                    width: parent.width
                    settings: panel.settings
                    panel: panel
                    query: panel.query
                    visible: panel.searching
                }

                Loader {
                    id: pageLoader
                    width: parent.width
                    visible: !panel.searching
                    sourceComponent: panel.page === "bar" ? barPage
                                   : panel.page === "colors" ? colorsPage
                                   : panel.page === "desktop" ? desktopPage
                                                             : genericPage
                    height: item ? item.implicitHeight : 0

                    onLoaded: {
                        item.panel = panel;
                    }
                }
            }
        }

        // Footer ---------------------------------------------------------
        Item {
            id: footer
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 18
            anchors.left: parent.left
            anchors.leftMargin: 26
            anchors.right: parent.right
            anchors.rightMargin: 26
            height: 32

            Rectangle {
                id: savedDot
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 6
                height: 6
                radius: 3
                color: panel.statusMessage !== "" ? Theme.primary : Theme.success
            }

            Text {
                anchors.left: savedDot.right
                anchors.leftMargin: 8
                anchors.right: footerActions.left
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                text: panel.statusMessage !== ""
                      ? panel.statusMessage : "All changes saved"
                color: panel.statusMessage !== ""
                       ? Theme.onSurface : Theme.outlineVariant
                elide: Text.ElideMiddle
                font.family: Theme.fontFamily
                font.pixelSize: Theme.uiHint
            }

            Row {
                id: footerActions
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                BarButton {
                    label: "Reset all"
                    horizontalPadding: 10
                    labelSize: Theme.uiBody
                    onClicked: panel.settings.reset()
                }

                Rectangle {
                    width: doneText.implicitWidth + 26
                    height: 32
                    radius: 9
                    color: doneTouch.containsMouse
                           ? Theme.alpha(Theme.primary, 0.26)
                           : Theme.alpha(Theme.primary, 0.18)
                    border.width: 1
                    border.color: Theme.alpha(Theme.primary, 0.45)

                    Text {
                        id: doneText
                        anchors.centerIn: parent
                        text: "Done"
                        color: Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.uiBody
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: doneTouch
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: panel.close()
                    }
                }
            }
        }

        SettingsScrollBar {
            flick: scroller
            anchors.rightMargin: 6
            z: 2
        }

        // Soft edges so rows do not end mid-line against the header or footer.
        Rectangle {
            anchors.left: scroller.left
            anchors.right: scroller.right
            anchors.top: scroller.top
            height: 14
            visible: scroller.contentY > 1
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.background }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        Rectangle {
            anchors.left: scroller.left
            anchors.right: scroller.right
            anchors.bottom: scroller.bottom
            height: 16
            visible: scroller.contentY
                     < Math.max(0, scroller.contentHeight - scroller.height) - 1
            gradient: Gradient {
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 1.0; color: Theme.background }
            }
        }

        // The scroller is not interactive so dragging never scrolls it. A
        // WheelHandler inside a Flickable gets attached to its content item
        // and can be swallowed, so read the wheel from an overlay.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            hoverEnabled: false

            onWheel: function (wheel) {
                if (panel.selectItem !== null) {
                    wheel.accepted = true;
                    return;
                }
                var point = mapToItem(scroller, wheel.x, wheel.y);
                if (point.x < 0 || point.y < 0
                        || point.x > scroller.width || point.y > scroller.height)
                    return;
                var next = scroller.contentY - wheel.angleDelta.y / 2;
                scroller.contentY = Theme.clamp(next, 0,
                                                Math.max(0, scroller.contentHeight
                                                            - scroller.height));
            }
        }
    }

    // Page bodies ---------------------------------------------------------
    Component { id: genericPage; SettingsPage { } }
    Component { id: barPage; SettingsBarLayout { } }
    Component { id: desktopPage; DesktopCavaSettings { } }
    Component { id: colorsPage; SettingsColors { } }

    // Dropdown overlay ----------------------------------------------------
    SettingsDropdown {
        id: selectOverlay
        panelRef: panel
    }

    SettingsColorDialog {
        id: colorDialog
        panelRef: panel
    }
}
