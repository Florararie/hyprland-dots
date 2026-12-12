import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "./BarLayout.js" as BarLayout
import "../core"
import "../services"
import "../panels"
import "../components"

PanelWindow {
    id: bar

    property ShellState state
    property SettingsStore settings
    property MediaController media
    property HyprlandBridge bridge
    property NotificationService notificationSvc: null
    property var weather: null
    property var stats: null
    property var nightLight: null
    property ClipboardService clipboard: null
    property var wifiScanner: null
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
    readonly property int marginLeft: settings ? settings.marginLeft : Theme.barMargin
    readonly property int marginRight: settings ? settings.marginRight : Theme.barMargin
    readonly property int barPadding: settings ? settings.barPadding : Theme.barPadding
    readonly property int moduleSpacing: settings ? settings.moduleSpacing : Theme.clusterGap
    readonly property bool floating: settings ? settings.barFloating : false

    // A solid bar pulls its popouts down from under itself: they sit flush
    // against the bar and flare out into shoulders where they meet it. The
    // floating pill bar keeps the detached panels with a gap.
    readonly property bool panelsAttached: settings !== null && !floating
    readonly property int panelFlare: panelsAttached ? Theme.panelFlare : 0

    // Panels shape themselves from this, so every popout matches the bar.
    Binding {
        target: Theme
        property: "panelsAttached"
        value: bar.panelsAttached
        restoreMode: Binding.RestoreNone
    }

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
        if (openPanel === "clipboard" && clipboard)
            clipboard.refresh();
        else if (openPanel === "weather" && weather)
            weather.refresh();
        syncPanelState();
    }

    onIsFocusedChanged: {
        if (bar.isFocused)
            syncPanelState();
    }

    // The shell keeps one global state.openPanel for IPC and the event bus;
    // only the focused bar may open a popout, so it is also the one that owns
    // that value.
    function syncPanelState() {
        if (!bar.isFocused || !bar.state)
            return;
        if (bar.state.openPanel !== bar.openPanel)
            bar.state.openPanel = bar.openPanel;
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

    // Distance from the clicked module down to the popout's top edge. Attached
    // panels start at the bar's lower edge; floating ones keep the usual gap.
    function popupOffsetY() {
        return panelsAttached
                ? surface.height - panelAnchor.y - Theme.panelOverlap
                : panelAnchor.height + 8;
    }

    // Left edge for a popout, preferring to open away from the nearest screen
    // edge but always kept inside the bar. Anchoring by the left edge (instead
    // of pinning the right one) keeps the window fully on screen when its
    // content changes size while it is open.
    function popupAnchorLeft(panelWidth) {
        var left = panelAnchor.x;
        if (panelAnchor.x > bar.width / 2)
            left = panelAnchor.x + panelAnchor.width - panelWidth;
        return Math.max(0, Math.min(bar.width - panelWidth, left));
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

            // Empty bar space, including spacers between modules, is a hot
            // zone for the workspace wheel. Modules with their own wheel
            // handlers receive the event first and keep their behaviour.
            onWheel: function (wheel) {
                if (!bar.settings || !bar.settings.workspaceScroll
                    || !bar.bridge || Math.abs(wheel.angleDelta.y) < 1)
                    return;
                bar.bridge.workspaceRelative(wheel.angleDelta.y > 0 ? 1 : -1);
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

            // The gradient is a raised sheen: a lighter top edge fading into
            // the background. Both stops come from the palette so light themes
            // keep a light plate instead of a fixed dark header.
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: Theme.alpha(Theme.isLight
                                       ? Theme.mix(Theme.background, "#ffffff", 0.45)
                                       : Theme.mix(Theme.background, "#ffffff", 0.055),
                                       settings ? settings.barOpacity : 0.96)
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

    // Popouts ------------------------------------------------------------
    BarPopup {
        id: dashboardPopup
        panelBar: bar
        anchorItem: panelAnchor
        open: bar.openPanel === "dashboard"
        contentWidth: dashboardLoader.panelWidth
        contentHeight: dashboardLoader.panelHeight

        LazyPanel {
            id: dashboardLoader
            open: dashboardPopup.visible
            anchors.fill: parent

            sourceComponent: Component {
                DashboardPanel {
                    anchors.fill: parent
                    state: bar.state
                    settings: bar.settings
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
                    onSettingsRequested: {
                        bar.openPanel = "";
                        bar.state.settingsOpen = true;
                    }
                }
            }
        }
    }

    BarPopup {
        id: clockPopup
        panelBar: bar
        anchorItem: panelAnchor
        open: bar.openPanel === "clock"
        contentWidth: clockLoader.panelWidth
        contentHeight: clockLoader.panelHeight

        LazyPanel {
            id: clockLoader
            open: clockPopup.visible
            anchors.fill: parent

            sourceComponent: Component {
                CalendarPanel {
                    anchors.fill: parent
                    settings: bar.settings
                    active: clockPopup.visible
                }
            }
        }
    }

    BarPopup {
        id: mediaPopup
        panelBar: bar
        anchorItem: panelAnchor
        open: bar.openPanel === "media"
        contentWidth: mediaLoader.panelWidth
        contentHeight: mediaLoader.panelHeight

        LazyPanel {
            id: mediaLoader
            open: mediaPopup.visible
            anchors.fill: parent

            sourceComponent: Component {
                MediaPanel {
                    anchors.fill: parent
                    media: bar.media
                }
            }
        }
    }

    BarPopup {
        id: volumePopup
        panelBar: bar
        anchorItem: panelAnchor
        open: bar.openPanel === "volume"
        contentWidth: volumeLoader.panelWidth
        contentHeight: volumeLoader.panelHeight

        LazyPanel {
            id: volumeLoader
            open: volumePopup.visible
            anchors.fill: parent

            sourceComponent: Component {
                VolumePanel {
                    anchors.fill: parent
                }
            }
        }
    }

    BarPopup {
        id: networkPopup
        panelBar: bar
        anchorItem: panelAnchor
        open: bar.openPanel === "network"
        contentWidth: networkLoader.panelWidth
        contentHeight: networkLoader.panelHeight

        LazyPanel {
            id: networkLoader
            open: networkPopup.visible
            anchors.fill: parent

            sourceComponent: Component {
                NetworkPanel {
                    anchors.fill: parent
                    active: networkPopup.visible
                    scanner: bar.wifiScanner
                }
            }
        }
    }

    BarPopup {
        id: bluetoothPopup
        panelBar: bar
        anchorItem: panelAnchor
        open: bar.openPanel === "bluetooth"
        contentWidth: bluetoothLoader.panelWidth
        contentHeight: bluetoothLoader.panelHeight

        LazyPanel {
            id: bluetoothLoader
            open: bluetoothPopup.visible
            anchors.fill: parent

            sourceComponent: Component {
                BluetoothPanel {
                    anchors.fill: parent
                    active: bluetoothPopup.visible
                }
            }
        }
    }

    BarPopup {
        id: notificationsPopup
        panelBar: bar
        anchorItem: panelAnchor
        open: bar.openPanel === "notifications"
        contentWidth: notificationsLoader.panelWidth
        contentHeight: notificationsLoader.panelHeight

        LazyPanel {
            id: notificationsLoader
            open: notificationsPopup.visible
            anchors.fill: parent

            sourceComponent: Component {
                NotificationsPanel {
                    anchors.fill: parent
                    state: bar.state
                    settings: bar.settings
                    service: bar.notificationSvc
                }
            }
        }
    }

    BarPopup {
        id: clipboardPopup
        panelBar: bar
        anchorItem: panelAnchor
        open: bar.openPanel === "clipboard"
        contentWidth: clipboardLoader.panelWidth
        contentHeight: clipboardLoader.panelHeight

        LazyPanel {
            id: clipboardLoader
            open: clipboardPopup.visible
            anchors.fill: parent

            sourceComponent: Component {
                ClipboardPanel {
                    anchors.fill: parent
                    entries: bar.clipboard ? bar.clipboard.entries : []
                    pinned: bar.clipboard ? bar.clipboard.pinned : []
                    paused: bar.clipboard ? bar.clipboard.paused : false
                    active: clipboardPopup.visible
                    copy: function (id) {
                        if (bar.clipboard)
                            bar.clipboard.copy(id);
                        bar.openPanel = "";
                    }
                    copyText: function (text) {
                        if (bar.clipboard)
                            bar.clipboard.copyText(text);
                        bar.openPanel = "";
                    }
                    pin: function (id) { if (bar.clipboard) bar.clipboard.pin(id); }
                    unpin: function (id) { if (bar.clipboard) bar.clipboard.unpin(id); }
                    togglePaused: function () {
                        if (bar.clipboard)
                            bar.clipboard.setPaused(!bar.clipboard.paused);
                    }
                    remove: function (id) { if (bar.clipboard) bar.clipboard.remove(id); }
                    clearAll: function () { if (bar.clipboard) bar.clipboard.clearAll(); }
                    refresh: function () { if (bar.clipboard) bar.clipboard.refresh(); }
                }
            }
        }
    }

    BarPopup {
        id: weatherPopup
        panelBar: bar
        anchorItem: panelAnchor
        open: bar.openPanel === "weather"
        contentWidth: weatherLoader.panelWidth
        contentHeight: weatherLoader.panelHeight

        LazyPanel {
            id: weatherLoader
            open: weatherPopup.visible
            anchors.fill: parent

            sourceComponent: Component {
                WeatherPanel {
                    anchors.fill: parent
                    weather: bar.weather
                }
            }
        }
    }

    BarPopup {
        id: batteryPopup
        panelBar: bar
        anchorItem: panelAnchor
        open: bar.openPanel === "battery"
        contentWidth: batteryLoader.panelWidth
        contentHeight: batteryLoader.panelHeight

        LazyPanel {
            id: batteryLoader
            open: batteryPopup.visible
            anchors.fill: parent

            sourceComponent: Component {
                BatteryPanel {
                    anchors.fill: parent
                }
            }
        }
    }

    BarPopup {
        id: systemPopup
        panelBar: bar
        anchorItem: panelAnchor
        open: bar.openPanel === "system"
        contentWidth: systemLoader.panelWidth
        contentHeight: systemLoader.panelHeight

        LazyPanel {
            id: systemLoader
            open: systemPopup.visible
            anchors.fill: parent

            sourceComponent: Component {
                SystemPanel {
                    anchors.fill: parent
                    stats: bar.stats
                }
            }
        }
    }
}
