import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

// Optional wallpaper picker. A Quickshell front end for
// scripts/wallpapers.sh
PanelWindow {
    id: menu

    required property ShellState state
    property SettingsStore settings

    property var wallpaperList: []
    property string selectedMonitor: ""
    property string currentPath: ""
    property string fitMode: "cover"

    readonly property var monitors: {
        var list = [];
        var values = Hyprland.monitors.values;
        for (var i = 0; i < values.length; i++)
            list.push(values[i].name);
        return list;
    }

    readonly property var fitModes: ["cover", "contain", "fill", "tile"]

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
    visible: state.wallpaperOpen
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
    WlrLayershell.namespace: "quickshell-wallpaper"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function close() {
        menu.state.wallpaperOpen = false;
    }

    function refreshList() {
        if (!listProcess.running)
            listProcess.running = true;
    }

    function readCurrent() {
        if (menu.selectedMonitor === "")
            return;
        currentProcess.command = ["bash", menu.scriptPath, "current",
                                  menu.selectedMonitor];
        if (!currentProcess.running)
            currentProcess.running = true;
        fitProcess.command = ["bash", menu.scriptPath, "fit",
                              menu.selectedMonitor];
        if (!fitProcess.running)
            fitProcess.running = true;
    }

    function apply(wallpaper) {
        if (menu.selectedMonitor === "" || wallpaper === "")
            return;
        applyProcess.command = ["bash", menu.scriptPath, "set",
                                menu.selectedMonitor, wallpaper, menu.fitMode];
        applyProcess.running = true;
        menu.currentPath = wallpaper;
    }

    function columns() {
        return Math.max(1, Math.round(grid.width / grid.cellWidth));
    }

    // Keep the keyboard selection on the applied wallpaper when the menu
    // opens, so arrow keys continue from where the user is.
    function syncSelection() {
        if (menu.wallpaperList.length === 0) {
            grid.currentIndex = 0;
            return;
        }
        var index = menu.wallpaperList.indexOf(menu.currentPath);
        if (index < 0)
            index = Math.max(0, Math.min(menu.wallpaperList.length - 1,
                                        grid.currentIndex));
        grid.currentIndex = index;
        grid.positionViewAtIndex(index, GridView.Contain);
    }

    function moveSelection(dx, dy) {
        if (menu.wallpaperList.length === 0)
            return;
        var next = grid.currentIndex;
        if (dx !== 0)
            next += dx;
        if (dy !== 0)
            next += dy * menu.columns();
        next = Math.max(0, Math.min(menu.wallpaperList.length - 1, next));
        grid.currentIndex = next;
        grid.positionViewAtIndex(next, GridView.Contain);
    }

    function applySelected() {
        if (menu.wallpaperList.length === 0)
            return;
        menu.apply(menu.wallpaperList[grid.currentIndex]);
    }

    readonly property string scriptPath: Quickshell.shellDir
                                         + "/scripts/wallpapers.sh"

    onVisibleChanged: {
        if (!visible)
            return;

        var focused = Hyprland.focusedMonitor;
        var available = monitors;
        if (focused && available.indexOf(focused.name) >= 0)
            selectedMonitor = focused.name;
        else if (available.length > 0)
            selectedMonitor = available[0];
        else
            selectedMonitor = "";

        refreshList();
        readCurrent();
        if (keyCatcher)
            Qt.callLater(function () { keyCatcher.forceActiveFocus(); });
    }

    onSelectedMonitorChanged: readCurrent()
    onCurrentPathChanged: syncSelection()

    IpcHandler {
        target: "wallpaper"

        function toggle() {
            menu.state.wallpaperOpen = !menu.state.wallpaperOpen;
        }
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: menu.close()
        Keys.onPressed: function (event) {
            if (event.key === Qt.Key_Left || event.key === Qt.Key_A) {
                menu.moveSelection(-1, 0);
                event.accepted = true;
            } else if (event.key === Qt.Key_Right || event.key === Qt.Key_D) {
                menu.moveSelection(1, 0);
                event.accepted = true;
            } else if (event.key === Qt.Key_Up || event.key === Qt.Key_W) {
                menu.moveSelection(0, -1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Down || event.key === Qt.Key_S) {
                menu.moveSelection(0, 1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Space
                       || event.key === Qt.Key_Return
                       || event.key === Qt.Key_Enter) {
                menu.applySelected();
                event.accepted = true;
            }
        }
    }

    Process {
        id: listProcess
        command: ["bash", menu.scriptPath, "list"]

        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.split("\n");
                var next = [];
                for (var i = 0; i < lines.length; i++) {
                    var line = lines[i].trim();
                    if (line !== "")
                        next.push(line);
                }
                menu.wallpaperList = next;
                menu.syncSelection();
            }
        }
    }

    Process {
        id: currentProcess

        stdout: StdioCollector {
            onStreamFinished: menu.currentPath = text.trim()
        }
    }

    Process {
        id: fitProcess

        stdout: StdioCollector {
            onStreamFinished: {
                var value = text.trim();
                if (menu.fitModes.indexOf(value) >= 0)
                    menu.fitMode = value;
            }
        }
    }

    Process {
        id: applyProcess

        onExited: menu.close()
    }

    MenuBackdrop {
        anchors.fill: parent
        settings: menu.settings
        onDismissed: menu.close()
    }

    Rectangle {
        id: card
        width: Math.min(900, parent.width - 80)
        height: cardColumn.implicitHeight + 36
        anchors.centerIn: parent
        radius: 18
        color: Theme.alpha(Theme.background, 0.98)
        border.width: 1
        border.color: Theme.alpha(Theme.primary, 0.34)

        opacity: menu.visible ? 1 : 0
        scale: menu.visible ? 1 : 0.97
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
            anchors.topMargin: 18
            anchors.left: parent.left
            anchors.leftMargin: 22
            width: parent.width - 44
            spacing: 14

            Item {
                width: parent.width
                height: 20

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "WALLPAPERS"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.4
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: menu.wallpaperList.length + " images   WASD / arrows · Space apply · ESC close"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.alpha(Theme.onSurface, 0.08)
            }

            // Monitor / fit controls -------------------------------------
            Item {
                width: parent.width
                height: 30

                Row {
                    id: monitorRow
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Repeater {
                        model: menu.monitors

                        delegate: BarButton {
                            required property string modelData
                            label: modelData
                            labelSize: Theme.fontXs
                            horizontalPadding: 10
                            active: menu.selectedMonitor === modelData
                            accent: Theme.primary
                            onClicked: menu.selectedMonitor = modelData
                        }
                    }
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Repeater {
                        model: menu.fitModes

                        delegate: BarButton {
                            required property string modelData
                            label: modelData
                            labelSize: Theme.fontXs
                            horizontalPadding: 9
                            active: menu.fitMode === modelData
                            accent: Theme.secondary
                            onClicked: menu.fitMode = modelData
                        }
                    }
                }
            }

            GridView {
                id: grid
                width: parent.width
                height: Math.min(430, Math.max(180, contentHeight))
                clip: true
                cellWidth: width / 3
                cellHeight: 138
                boundsBehavior: Flickable.StopAtBounds

                model: menu.wallpaperList

                delegate: Item {
                    id: wallCell
                    required property string modelData
                    required property int index

                    readonly property bool isCurrent: menu.currentPath === modelData
                    readonly property bool isSelected: grid.currentIndex === index
                    readonly property string fileName: modelData.substring(
                                                           modelData.lastIndexOf("/") + 1)

                    width: grid.cellWidth
                    height: grid.cellHeight

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 5
                        radius: 12
                        color: Theme.alpha(Theme.surfaceContainer, 0.9)
                        // One outline only: the item the keyboard/pointer is
                        // currently on. The applied wallpaper keeps its pink
                        // filename but no second border.
                        border.width: wallCell.isSelected ? 2 : 1
                        border.color: wallCell.isSelected
                                      ? Theme.primary
                                      : wallTouch.containsMouse
                                        ? Theme.alpha(Theme.secondary, 0.5)
                                        : Theme.alpha(Theme.onSurface, 0.07)

                        Behavior on border.color {
                            ColorAnimation { duration: Theme.animFast }
                        }
                    }

                    // Rounded thumbnail. A plain clip is rectangular in Qt
                    // Quick, so the image is masked with a rounded rectangle
                    // to follow the card's corners.
                    Item {
                        id: thumbFrame
                        anchors.fill: parent
                        anchors.margins: 8
                        anchors.bottomMargin: 30

                        Image {
                            id: thumbSource
                            anchors.fill: parent
                            source: "file://" + wallCell.modelData
                            sourceSize.width: 360
                            sourceSize.height: 220
                            asynchronous: true
                            fillMode: Image.PreserveAspectCrop
                            cache: false
                            visible: false
                            layer.enabled: true
                        }
                    }

                    Rectangle {
                        id: thumbMask
                        anchors.fill: thumbFrame
                        radius: 8
                        // Matches the card behind it, so the mask itself is
                        // invisible where the effect does not cover it.
                        color: Theme.alpha(Theme.surfaceContainer, 0.9)
                        layer.enabled: true
                    }

                    MultiEffect {
                        anchors.fill: thumbFrame
                        source: thumbSource
                        maskEnabled: true
                        maskSource: thumbMask
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 9
                        text: wallCell.fileName
                        color: wallCell.isCurrent ? Theme.primary : Theme.onSurfaceVariant
                        elide: Text.ElideMiddle
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }

                    MouseArea {
                        id: wallTouch
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            grid.currentIndex = wallCell.index;
                            menu.apply(wallCell.modelData);
                        }
                    }
                }
            }

            Text {
                width: parent.width
                visible: menu.wallpaperList.length === 0
                height: visible ? 60 : 0
                text: "No wallpapers found in ~/.config/hypr/images/wallpapers"
                color: Theme.outlineVariant
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }
        }
    }
}
