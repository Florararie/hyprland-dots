import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../core/Emoji.js" as Emoji
import "../core"
import "../services"
import "../components"

// Full-screen overlay picker with its own text field. It is a separate layer
// surface instead of a bar popup so the search box can take exclusive keyboard
// focus reliably.
PanelWindow {
    id: picker

    required property ShellState state
    property SettingsStore settings

    property string query: ""
    property var results: Emoji.all
    property int selected: 0
    property string status: ""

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
    visible: state.emojiOpen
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
    WlrLayershell.namespace: "quickshell-emoji"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function refresh() {
        results = Emoji.search(query);
        selected = 0;
        if (grid)
            grid.positionViewAtBeginning();
        status = "";
    }

    // Number of emoji per grid row, so Up/Down can move straight down
    // instead of assuming a fixed row width.
    readonly property int gridColumns: grid ? grid.columnCount : 1

    function move(delta) {
        if (results.length === 0)
            return;
        selected = (selected + delta + results.length) % results.length;
        if (grid)
            grid.positionViewAtIndex(selected, GridView.Contain);
    }

    function copy(row) {
        if (!row)
            return;
        Quickshell.clipboardText = row[0];
        status = row[0] + " copied";
        statusTimer.restart();
    }

    function copySelected() {
        if (results.length > 0)
            copy(results[selected]);
    }

    IpcHandler {
        target: "emoji"

        function toggle() {
            picker.state.emojiOpen = !picker.state.emojiOpen;
        }
    }

    onVisibleChanged: {
        if (visible) {
            queryInput.text = "";
            query = "";
            refresh();
            Qt.callLater(function () { queryInput.forceActiveFocus(); });
        }
    }

    Timer {
        id: statusTimer
        interval: 1400
        onTriggered: picker.status = ""
    }

    MenuBackdrop {
        anchors.fill: parent
        settings: picker.settings
        onDismissed: picker.state.emojiOpen = false
    }

    Rectangle {
        id: card
        width: Math.min(600, parent.width - 120)
        height: cardColumn.implicitHeight + 24
        anchors.centerIn: parent
        radius: 18
        color: Theme.alpha(Theme.background, 0.985)
        border.width: 1
        border.color: Theme.alpha(Theme.primary, 0.34)

        opacity: picker.visible ? 1 : 0
        scale: picker.visible ? 1 : 0.96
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
                height: 46
                radius: 12
                color: Theme.alpha(Theme.surfaceContainer, 0.9)
                border.width: 2
                border.color: Theme.alpha(Theme.secondary, 0.5)

                Text {
                    id: searchIcon
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\uf118"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(15)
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
                    font.pixelSize: Theme.fontSize(14)
                    clip: true
                    onTextChanged: {
                        picker.query = text;
                        picker.refresh();
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: queryInput.text === ""
                        text: "Search emoji…"
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(14)
                    }

                    Keys.onPressed: function (event) {
                        if (event.key === Qt.Key_Escape) {
                            picker.state.emojiOpen = false;
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Down) {
                            picker.move(picker.gridColumns);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up) {
                            picker.move(-picker.gridColumns);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Right) {
                            picker.move(1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Left) {
                            picker.move(-1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Return
                                   || event.key === Qt.Key_Enter) {
                            picker.copySelected();
                            event.accepted = true;
                        }
                    }
                }

                Text {
                    id: escHint
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: picker.status !== "" ? picker.status : "ESC"
                    color: picker.status !== "" ? Theme.success : Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }

            GridView {
                id: grid
                width: parent.width
                height: Math.min(contentHeight, 400)
                visible: picker.results.length > 0
                clip: true
                model: picker.results
                // Spread the columns over the full width so the grid lines up
                // with the search box instead of leaving a gap on the right.
                readonly property int columnCount: Math.max(1, Math.floor(width / 46))
                cellWidth: width / columnCount
                cellHeight: 46
                boundsBehavior: Flickable.StopAtBounds
                currentIndex: picker.selected

                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index

                    readonly property bool isSelected: picker.selected === index

                    width: grid.cellWidth
                    height: grid.cellHeight

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: 8
                        color: cell.isSelected
                               ? Theme.alpha(Theme.primary, 0.20)
                               : cellTouch.containsMouse
                                 ? Theme.alpha(Theme.onSurface, 0.07)
                                 : "transparent"
                        border.width: cell.isSelected ? 1 : 0
                        border.color: Theme.alpha(Theme.primary, 0.45)

                        Behavior on color {
                            ColorAnimation { duration: Theme.animFast }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: cell.modelData[0]
                            font.family: "Noto Color Emoji"
                            font.pixelSize: Theme.fontSize(24)
                        }

                        MouseArea {
                            id: cellTouch
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                picker.selected = cell.index;
                                picker.copy(cell.modelData);
                            }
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
                    text: picker.results.length === 0
                          ? "No emoji matches"
                          : picker.results.length + " emoji"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 2
                    text: "click to copy   ↵ copy first result"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }
        }
    }
}
