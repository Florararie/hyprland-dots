import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "BarLayout.js" as BarLayout

PanelWindow {
    id: bar

    property ShellState state
    property SettingsStore settings
    property MediaController media
    property HyprlandBridge bridge
    property var notifications: []
    property var dismissNotification: function (id) {}
    property var clearNotifications: function () {}
    property var invokeNotification: function (id, actionId) {}
    property var weather: null
    property var stats: null
    property var nightLight: null
    property var clipboardEntries: []
    property var refreshClipboard: function () {}
    property var copyClipboard: function (id) {}
    property var deleteClipboard: function (id) {}
    property var clearClipboard: function () {}
    property string openPanel: ""
    property bool grabArmed: false

    property var trayHandle: null
    property var trayAnchorItem: null
    property bool trayGrabArmed: false

    // A stable item used as the anchor for every popout. It is moved to the
    // module that was clicked, which keeps popups working with duplicate
    // modules and avoids holding references to delegates that get recreated.

    readonly property int barHeight: settings ? settings.barHeight : Theme.barHeight
    readonly property int marginTop: settings ? settings.marginTop : Theme.barMargin
    readonly property int marginBottom: settings ? settings.marginBottom : Theme.barMargin
    readonly property int marginLeft: settings ? settings.marginLeft : Theme.barMargin
    readonly property int marginRight: settings ? settings.marginRight : Theme.barMargin
    readonly property int barPadding: settings ? settings.barPadding : Theme.barPadding
    readonly property int moduleSpacing: settings ? settings.moduleSpacing : Theme.clusterGap
    readonly property bool floating: settings ? settings.barFloating : false

    readonly property var barLayout: settings && screen
                                     ? settings.layoutFor(screen.name)
                                     : ({ "left": [], "center": [], "right": [] })
    readonly property var leftModules: barLayout.left ? barLayout.left : []
    readonly property var centerModules: barLayout.center ? barLayout.center : []
    readonly property var rightModules: barLayout.right ? barLayout.right : []

    readonly property bool isFocused: screen !== null && Hyprland.focusedMonitor !== null
                                      && Hyprland.focusedMonitor.name === screen.name

    // Auto-hide / smart hide. The bar stays mapped and slides its top margin
    // off screen, leaving a few pixels as the reveal target, so no extra
    // layer-shell surface is needed.
    property bool barPeek: false

    // With auto-hide on, the window also covers the screen gap above the bar
    // so hovering anywhere from the top edge down keeps it revealed.
    readonly property int autoHideGap: settings !== null && settings.barAutoHide
                                       ? bar.marginTop : 0

    readonly property var monitor: {
        if (!screen)
            return null;
        var monitors = Hyprland.monitors.values;
        for (var i = 0; i < monitors.length; i++) {
            if (monitors[i].name === screen.name)
                return monitors[i];
        }
        return null;
    }

    // HyprlandWorkspace updates this from compositor events, so there is no
    // polling timer and no reliance on lastIpcObject being refreshed.
    readonly property bool workspaceFullscreen: monitor && monitor.activeWorkspace
                                                 ? monitor.activeWorkspace.hasFullscreen
                                                 : false

    readonly property bool autoHidden: settings !== null && settings.barAutoHide
                                       && !barPeek
    readonly property bool fullscreenHidden: settings !== null
                                             && settings.barHideOnFullscreen
                                             && workspaceFullscreen
                                             && !barPeek
    readonly property bool barHidden: autoHidden || fullscreenHidden

    readonly property int flexTotal: BarLayout.flexCount(leftModules)
                                     + BarLayout.flexCount(centerModules)
                                     + BarLayout.flexCount(rightModules)
    readonly property real innerWidth: Math.max(0, width - barPadding * 2)
    readonly property real spareSpace: Math.max(0, innerWidth
                                                 - leftRow.baseWidth
                                                 - centerRow.baseWidth
                                                 - rightRow.baseWidth)
    readonly property real leftFlexSpace: flexTotal > 0
                                          ? spareSpace * BarLayout.flexCount(leftModules) / flexTotal
                                          : 0
    readonly property real centerFlexSpace: flexTotal > 0
                                            ? spareSpace * BarLayout.flexCount(centerModules) / flexTotal
                                            : 0
    readonly property real rightFlexSpace: flexTotal > 0
                                           ? spareSpace * BarLayout.flexCount(rightModules) / flexTotal
                                           : 0
    readonly property int sectionGap: 8

    onOpenPanelChanged: {
        grabTimer.stop();
        grabArmed = false;
        if (openPanel !== "")
            grabTimer.restart();
        else if (autoHideAllowed())
            hideTimer.restart();
        if (openPanel === "clipboard")
            refreshClipboard();
        else if (openPanel === "weather" && weather)
            weather.refresh();
    }

    // Hide again once nothing keeps the bar revealed; called after panels or
    // the settings window close instead of waiting for another hover cycle.
    function autoHideAllowed() {
        return bar.settings !== null && bar.settings.barAutoHide
               && !barHover.hovered && !gapHover.hovered
               && bar.openPanel === ""
               && !(bar.state && bar.state.settingsOpen);
    }

    Connections {
        target: bar.state
        function onPanelRequested(name) {
            if (bar.isFocused)
                bar.togglePanel(name);
        }
        function onSettingsOpenChanged() {
            if (bar.state.settingsOpen)
                hideTimer.stop();
            else if (autoHideAllowed())
                hideTimer.restart();
        }
    }

    Connections {
        target: bar.settings
        function onBarAutoHideChanged() {
            if (!bar.settings.barAutoHide) {
                hideTimer.stop();
                return;
            }
            if (bar.state && bar.state.settingsOpen) {
                // Toggled from the settings window: no pointer is over the bar,
                // so hide right away instead of waiting for a hover cycle.
                hideTimer.stop();
                bar.barPeek = false;
            } else if (autoHideAllowed()) {
                hideTimer.restart();
            }
        }
    }

    function popupEdges() {
        // Prefer opening away from the nearest screen edge.
        return panelAnchor.x > bar.width / 2
               ? (Edges.Bottom | Edges.Right)
               : (Edges.Bottom | Edges.Left);
    }

    function popupGravity() {
        return panelAnchor.x > bar.width / 2
               ? (Edges.Bottom | Edges.Left)
               : (Edges.Bottom | Edges.Right);
    }

    // Right-clicking the bar opens the dashboard under the pointer.
    function toggleDashboardAt(x) {
        if (openPanel === "dashboard") {
            openPanel = "";
            return;
        }
        panelAnchor.x = Math.max(0, Math.min(bar.width, x));
        panelAnchor.y = 0;
        panelAnchor.width = 1;
        panelAnchor.height = bar.barHeight;
        openPanel = "dashboard";
    }

    function togglePanel(name, source) {
        var next = openPanel === name ? "" : name;
        if (next !== "") {
            if (source) {
                var point = source.mapToItem(surface, 0, 0);
                panelAnchor.x = point.x;
                panelAnchor.y = point.y;
                panelAnchor.width = Math.max(1, source.width);
                panelAnchor.height = Math.max(1, source.height);
            } else if (openPanel !== "dashboard") {
                // Opened by IPC with no module click to reference. A panel
                // opened from the dashboard keeps the dashboard's anchor so
                // it appears where the dashboard did instead of jumping to
                // the middle of the bar.
                panelAnchor.x = bar.width / 2;
                panelAnchor.y = 0;
                panelAnchor.width = 1;
                panelAnchor.height = bar.barHeight;
            }
        }
        openPanel = next;
        if (next === "notifications" && state)
            state.unread = 0;
    }

    function openTrayMenu(handle, item) {
        openPanel = "";
        // Set the anchor first: Quickshell snapshots the anchor when the menu
        // becomes visible, so a late item would leave the popup unplaced.
        trayAnchorItem = item;
        trayGrabArmed = false;
        trayHandle = handle;
        trayGrabTimer.restart();
    }

    function closeTrayMenu() {
        trayHandle = null;
        trayAnchorItem = null;
        trayGrabArmed = false;
    }

    anchors {
        top: true
        left: true
        right: true
    }

    margins {
        top: bar.barHidden
             ? -Math.max(0, bar.barHeight + bar.autoHideGap - 4)
             : (bar.autoHideGap > 0 ? 0 : bar.marginTop)
        left: bar.marginLeft
        right: bar.marginRight
    }

    implicitHeight: bar.barHeight + bar.autoHideGap
    color: "transparent"
    exclusionMode: ExclusionMode.Auto
    // Quickshell adds the window's margins to the exclusive zone, so this is
    // just the bar itself. Reserving more leaves a dead strip under the bar.
    // Auto-hiding bars reserve nothing, otherwise windows would jump every
    // time the bar slides in or out.
    exclusiveZone: bar.barHidden || (settings && settings.barAutoHide)
                   ? 0 : bar.barHeight

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell"
    // Popups are children of this surface, so they can only receive keys when
    // the bar asks for keyboard interactivity. Grab it while a panel is open
    // so Escape works no matter where the pointer is; otherwise stay out of
    // the way of the focused application.
    WlrLayershell.keyboardFocus: bar.openPanel !== ""
                                 ? WlrKeyboardFocus.Exclusive
                                 : WlrKeyboardFocus.None

    // Held by the manual toggle, or automatically while media is playing.
    IdleInhibitor {
        enabled: (bar.state ? bar.state.idleInhibit : false)
                 || (bar.settings && bar.settings.idleInhibitOnPlayback
                     && bar.media && bar.media.anyPlaying)
        window: bar
    }

    Timer {
        id: hideTimer
        interval: 700
        onTriggered: {
            if (autoHideAllowed())
                bar.barPeek = false;
        }
    }

    // Extra reveal target above the bar, covering the screen gap.
    Item {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: bar.autoHideGap

        HoverHandler {
            id: gapHover

            onHoveredChanged: {
                if (hovered) {
                    hideTimer.stop();
                    bar.barPeek = true;
                } else if (bar.openPanel === "") {
                    hideTimer.restart();
                }
            }
        }
    }

    Rectangle {
        id: surface
        anchors.fill: parent
        anchors.topMargin: bar.autoHideGap
        radius: settings ? settings.barRadius : Theme.barRadius

        // Must stay transparent: in floating mode the plate below is hidden
        // and this would otherwise paint a full-width white strip.
        color: "transparent"

        // Empty-space catcher. It sits underneath the module rows, so modules
        // keep their own left and right click behaviour; only clicks that no
        // module claimed reach this area. Right-click opens the dashboard at
        // the pointer, left-click closes an open panel.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: function (mouse) {
                if (mouse.button === Qt.RightButton)
                    bar.toggleDashboardAt(mouse.x);
                else if (bar.openPanel !== "")
                    bar.openPanel = "";
            }
        }

        // The solid bar plate. Floating mode hides it and BarSection draws a
        // pill behind each module instead.
        Rectangle {
            x: 0
            y: 0
            width: parent.width
            height: parent.height
            visible: !bar.floating
            radius: parent.radius
            border.width: 1
            border.color: Theme.alpha(Theme.primary, 0.30)

            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: Theme.alpha("#171728", settings ? settings.barOpacity : 0.96)
                }
                GradientStop {
                    position: 1.0
                    color: Theme.alpha(Theme.background, settings ? settings.barOpacity - 0.02 : 0.94)
                }
            }
        }

        // Escape catcher for the bar surface itself. The panel popups are
        // separate windows, so this covers the case where the compositor
        // routes the key to the parent surface instead.
        Item {
            anchors.fill: parent
            focus: bar.openPanel !== ""
            Keys.onEscapePressed: bar.openPanel = ""
        }

        HoverHandler {
            id: barHover

            onHoveredChanged: {
                if (hovered) {
                    hideTimer.stop();
                    bar.barPeek = true;
                } else if (bar.openPanel === "") {
                    hideTimer.restart();
                }
            }
        }

        // Zones -----------------------------------------------------------
        BarSection {
            id: leftRow
            x: bar.barPadding
            y: (surface.height - height) / 2
            visible: bar.leftModules.length > 0
            width: baseWidth + bar.leftFlexSpace
            modules: bar.leftModules
            bar: bar
            settings: bar.settings
            state: bar.state
            media: bar.media
            shellScreen: bar.screen
            spacing: bar.moduleSpacing
            flexSpace: bar.leftFlexSpace
        }

        BarSection {
            id: centerRow
            y: (surface.height - height) / 2
            visible: bar.centerModules.length > 0
            width: baseWidth + bar.centerFlexSpace
            x: Math.max(bar.barPadding + leftRow.width + bar.sectionGap,
                        Math.min(bar.width - bar.barPadding - rightRow.width
                                 - bar.sectionGap - width,
                                 (bar.width - width) / 2))
            modules: bar.centerModules
            bar: bar
            settings: bar.settings
            state: bar.state
            media: bar.media
            shellScreen: bar.screen
            spacing: bar.moduleSpacing
            flexSpace: bar.centerFlexSpace
        }

        // Invisible, stable popout anchor. Move it, never recreate it.
        Item {
            id: panelAnchor
            width: 1
            height: 1
            visible: false
        }

        BarSection {
            id: rightRow
            y: (surface.height - height) / 2
            visible: bar.rightModules.length > 0
            width: baseWidth + bar.rightFlexSpace
            x: bar.width - bar.barPadding - width
            modules: bar.rightModules
            bar: bar
            settings: bar.settings
            state: bar.state
            media: bar.media
            shellScreen: bar.screen
            spacing: bar.moduleSpacing
            flexSpace: bar.rightFlexSpace
        }
    }

    Timer {
        id: grabTimer
        interval: 150
        onTriggered: {
            if (bar.openPanel !== "")
                bar.grabArmed = true;
        }
    }

    HyprlandFocusGrab {
        active: bar.grabArmed
        windows: [bar, dashboardPopup, clockPopup, mediaPopup, volumePopup,
                  networkPopup, bluetoothPopup, notificationsPopup,
                  clipboardPopup, weatherPopup, batteryPopup, systemPopup]
        onCleared: {
            bar.grabArmed = false;
            if (bar.openPanel !== "")
                bar.openPanel = "";
        }
    }

    // Tray context menu ---------------------------------------------------
    TrayMenu {
        id: trayMenuPopup
        handle: bar.trayHandle
        open: bar.trayHandle !== null
        anchorWindow: bar
        anchorItem: bar.trayAnchorItem
        onDismissed: bar.closeTrayMenu()
    }

    Timer {
        id: trayGrabTimer
        interval: 140
        onTriggered: {
            if (bar.trayHandle !== null)
                bar.trayGrabArmed = true;
        }
    }

    HyprlandFocusGrab {
        active: bar.trayGrabArmed && bar.trayHandle !== null
        windows: [trayMenuPopup]
        onCleared: bar.closeTrayMenu()
    }

    // Shared popout entry animation --------------------------------------
    component PanelSlot: Item {
        id: slot
        property bool shown: false
        anchors.fill: parent
        opacity: shown ? 1 : 0
        scale: shown ? 1 : 0.97
        transformOrigin: Item.Top
        // Popout surfaces take the keyboard while they are open, so the
        // Escape handler lives with them rather than on the bar.
        focus: shown
        Keys.onEscapePressed: bar.openPanel = ""
        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.animNormal
                easing.type: Easing.OutCubic
            }
        }
    }

    // Popouts ------------------------------------------------------------
    PopupWindow {
        id: dashboardPopup
        visible: bar.openPanel === "dashboard"
        color: "transparent"
        implicitWidth: dashboardPanel.implicitWidth
        implicitHeight: dashboardPanel.implicitHeight

        anchor {
            item: panelAnchor
            rect: Qt.rect(0, panelAnchor.height + 8, panelAnchor.width, 0)
            edges: bar.popupEdges()
            gravity: bar.popupGravity()
        }

        onClosed: if (bar.openPanel === "dashboard") bar.openPanel = ""

        PanelSlot {
            shown: dashboardPopup.visible

            DashboardPanel {
                id: dashboardPanel
                anchors.fill: parent
                state: bar.state
                media: bar.media
                weather: bar.weather
                stats: bar.stats
                nightLight: bar.nightLight
                onWeatherRequested: bar.togglePanel("weather")
                onSystemRequested: bar.togglePanel("system")
                onLauncherRequested: {
                    bar.openPanel = "";
                    bar.state.launcherOpen = true;
                }
                onPowerRequested: {
                    bar.openPanel = "";
                    bar.state.powerOpen = true;
                }
                onSettingsRequested: {
                    bar.openPanel = "";
                    bar.state.settingsOpen = true;
                }
            }
        }
    }

    PopupWindow {
        id: clockPopup
        visible: bar.openPanel === "clock"
        color: "transparent"
        implicitWidth: calendarPanel.implicitWidth
        implicitHeight: calendarPanel.implicitHeight

        anchor {
            item: panelAnchor
            rect: Qt.rect(0, panelAnchor.height + 8, panelAnchor.width, 0)
            edges: bar.popupEdges()
            gravity: bar.popupGravity()
        }

        onClosed: if (bar.openPanel === "clock") bar.openPanel = ""

        PanelSlot {
            shown: clockPopup.visible

            CalendarPanel {
                id: calendarPanel
                anchors.fill: parent
                settings: bar.settings
            }
        }
    }

    PopupWindow {
        id: mediaPopup
        visible: bar.openPanel === "media"
        color: "transparent"
        implicitWidth: mediaPanel.implicitWidth
        implicitHeight: mediaPanel.implicitHeight

        anchor {
            item: panelAnchor
            rect: Qt.rect(0, panelAnchor.height + 8, panelAnchor.width, 0)
            edges: bar.popupEdges()
            gravity: bar.popupGravity()
        }

        onClosed: if (bar.openPanel === "media") bar.openPanel = ""

        PanelSlot {
            shown: mediaPopup.visible

            MediaPanel {
                id: mediaPanel
                anchors.fill: parent
                media: bar.media
            }
        }
    }

    PopupWindow {
        id: volumePopup
        visible: bar.openPanel === "volume"
        color: "transparent"
        implicitWidth: volumePanel.implicitWidth
        implicitHeight: volumePanel.implicitHeight

        anchor {
            item: panelAnchor
            rect: Qt.rect(0, panelAnchor.height + 8, panelAnchor.width, 0)
            edges: bar.popupEdges()
            gravity: bar.popupGravity()
        }

        onClosed: if (bar.openPanel === "volume") bar.openPanel = ""

        PanelSlot {
            shown: volumePopup.visible

            VolumePanel {
                id: volumePanel
                anchors.fill: parent
            }
        }
    }

    PopupWindow {
        id: networkPopup
        visible: bar.openPanel === "network"
        color: "transparent"
        implicitWidth: networkPanel.implicitWidth
        implicitHeight: networkPanel.implicitHeight

        anchor {
            item: panelAnchor
            rect: Qt.rect(0, panelAnchor.height + 8, panelAnchor.width, 0)
            edges: bar.popupEdges()
            gravity: bar.popupGravity()
        }

        onClosed: if (bar.openPanel === "network") bar.openPanel = ""

        PanelSlot {
            shown: networkPopup.visible

            NetworkPanel {
                id: networkPanel
                anchors.fill: parent
                active: networkPopup.visible
            }
        }
    }

    PopupWindow {
        id: bluetoothPopup
        visible: bar.openPanel === "bluetooth"
        color: "transparent"
        implicitWidth: bluetoothPanel.implicitWidth
        implicitHeight: bluetoothPanel.implicitHeight

        anchor {
            item: panelAnchor
            rect: Qt.rect(0, panelAnchor.height + 8, panelAnchor.width, 0)
            edges: bar.popupEdges()
            gravity: bar.popupGravity()
        }

        onClosed: if (bar.openPanel === "bluetooth") bar.openPanel = ""

        PanelSlot {
            shown: bluetoothPopup.visible

            BluetoothPanel {
                id: bluetoothPanel
                anchors.fill: parent
            }
        }
    }

    PopupWindow {
        id: notificationsPopup
        visible: bar.openPanel === "notifications"
                
        color: "transparent"
        implicitWidth: notificationsPanel.implicitWidth
        implicitHeight: notificationsPanel.implicitHeight

        anchor {
            item: panelAnchor
            rect: Qt.rect(0, panelAnchor.height + 8, panelAnchor.width, 0)
            edges: bar.popupEdges()
            gravity: bar.popupGravity()
        }

        onClosed: if (bar.openPanel === "notifications") bar.openPanel = ""

        PanelSlot {
            shown: notificationsPopup.visible

            NotificationsPanel {
                id: notificationsPanel
                anchors.fill: parent
                state: bar.state
                settings: bar.settings
                items: bar.notifications
                dismiss: bar.dismissNotification
                clearAll: bar.clearNotifications
                invoke: bar.invokeNotification
            }
        }
    }

    PopupWindow {
        id: clipboardPopup
        visible: bar.openPanel === "clipboard"
        color: "transparent"
        implicitWidth: clipboardPanel.implicitWidth
        implicitHeight: clipboardPanel.implicitHeight

        anchor {
            item: panelAnchor
            rect: Qt.rect(0, panelAnchor.height + 8, panelAnchor.width, 0)
            edges: bar.popupEdges()
            gravity: bar.popupGravity()
        }

        onClosed: if (bar.openPanel === "clipboard") bar.openPanel = ""

        PanelSlot {
            shown: clipboardPopup.visible

            ClipboardPanel {
                id: clipboardPanel
                anchors.fill: parent
                entries: bar.clipboardEntries
                active: clipboardPopup.visible
                copy: function (id) {
                    bar.copyClipboard(id);
                    bar.openPanel = "";
                }
                remove: bar.deleteClipboard
                clearAll: bar.clearClipboard
                refresh: bar.refreshClipboard
            }
        }
    }

    PopupWindow {
        id: weatherPopup
        visible: bar.openPanel === "weather"
        color: "transparent"
        implicitWidth: weatherPanel.implicitWidth
        implicitHeight: weatherPanel.implicitHeight

        anchor {
            item: panelAnchor
            rect: Qt.rect(0, panelAnchor.height + 8, panelAnchor.width, 0)
            edges: bar.popupEdges()
            gravity: bar.popupGravity()
        }

        onClosed: if (bar.openPanel === "weather") bar.openPanel = ""

        PanelSlot {
            shown: weatherPopup.visible

            WeatherPanel {
                id: weatherPanel
                anchors.fill: parent
                weather: bar.weather
            }
        }
    }

    PopupWindow {
        id: batteryPopup
        visible: bar.openPanel === "battery"
        color: "transparent"
        implicitWidth: batteryPanel.implicitWidth
        implicitHeight: batteryPanel.implicitHeight

        anchor {
            item: panelAnchor
            rect: Qt.rect(0, panelAnchor.height + 8, panelAnchor.width, 0)
            edges: bar.popupEdges()
            gravity: bar.popupGravity()
        }

        onClosed: if (bar.openPanel === "battery") bar.openPanel = ""

        PanelSlot {
            shown: batteryPopup.visible

            BatteryPanel {
                id: batteryPanel
                anchors.fill: parent
            }
        }
    }

    PopupWindow {
        id: systemPopup
        visible: bar.openPanel === "system"
        color: "transparent"
        implicitWidth: systemPanel.implicitWidth
        implicitHeight: systemPanel.implicitHeight

        anchor {
            item: panelAnchor
            rect: Qt.rect(0, panelAnchor.height + 8, panelAnchor.width, 0)
            edges: bar.popupEdges()
            gravity: bar.popupGravity()
        }

        onClosed: if (bar.openPanel === "system") bar.openPanel = ""

        PanelSlot {
            shown: systemPopup.visible

            SystemPanel {
                id: systemPanel
                anchors.fill: parent
                stats: bar.stats
            }
        }
    }
}
