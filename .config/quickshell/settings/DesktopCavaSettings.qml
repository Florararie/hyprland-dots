import QtQuick
import Quickshell
import "../components"
import "../core"
import "../core/DesktopCavaConfig.js" as DesktopCavaConfig
import "../bar"

// Desktop page: pick a display, then turn the wallpaper Cava visualizer on or
// off and tune it for that display only. Records live in
// settings.desktopCavaDisplays and are read by panels/DesktopCava.qml.
Item {
    id: page

    property var panel: null
    property string editMonitor: ""

    width: parent ? parent.width : 0
    implicitHeight: column.implicitHeight

    readonly property var settings: page.panel ? page.panel.settings : null
    readonly property var screens: Quickshell.screens
    readonly property var record: page.settings !== null
                                  && page.editMonitor !== ""
                                  ? page.settings.desktopCavaFor(page.editMonitor)
                                  : null
    // A saved record can be partial, so read through clean values.
    readonly property var cfg: DesktopCavaConfig.clean(page.record)
    readonly property bool on: !!page.record
                               && page.record.enabled !== false

    Component.onCompleted: page.pickMonitor()

    function pickMonitor() {
        if (page.editMonitor !== "")
            return;
        for (var i = 0; i < page.screens.length; i++) {
            if (page.settings && page.settings.desktopCavaFor(page.screens[i].name)) {
                page.editMonitor = page.screens[i].name;
                return;
            }
        }
        if (page.screens.length > 0)
            page.editMonitor = page.screens[0].name;
    }

    function write(record) {
        if (page.settings === null || page.editMonitor === "")
            return;
        page.settings.setDesktopCava(page.editMonitor, record);
    }

    function update(key, value) {
        var next = DesktopCavaConfig.clean(page.record);
        next[key] = value;
        page.write(next);
    }

    function setEnabled(enabled) {
        var next = DesktopCavaConfig.clean(page.record);
        next.enabled = enabled;
        page.write(next);
    }

    component Rule: Rectangle {
        x: 14
        width: parent.width - 28
        height: 1
        color: Theme.alpha(Theme.onSurface, 0.055)
    }

    component Card: Rectangle {
        id: card

        default property alias content: cardColumn.data

        width: page.width
        implicitHeight: cardColumn.implicitHeight
        radius: 12
        color: Theme.alpha(Theme.surfaceContainer, 0.62)
        border.width: 1
        border.color: Theme.alpha(Theme.onSurface, 0.055)

        Column {
            id: cardColumn
            width: parent.width
        }
    }

    Column {
        id: column
        width: page.width
        spacing: 14

        // Displays -------------------------------------------------------
        Card {
            Column {
                width: parent.width

                Item {
                    width: parent.width
                    height: 40

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 7
                        text: "DISPLAYS"
                        color: Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.uiHeading
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }
                }

                Flow {
                    width: parent.width - 28
                    x: 14
                    spacing: 8

                    Repeater {
                        model: page.screens

                        delegate: Rectangle {
                            id: chip
                            required property var modelData
                            readonly property bool selected: page.editMonitor
                                                             === modelData.name

                            implicitWidth: chipLabel.implicitWidth + 24
                            height: 30
                            radius: 8
                            color: chip.selected
                                   ? Theme.alpha(Theme.primary, 0.16)
                                   : chipTouch.containsMouse
                                     ? Theme.alpha(Theme.onSurface, 0.06)
                                     : "transparent"
                            border.width: 1
                            border.color: chip.selected
                                          ? Theme.alpha(Theme.primary, 0.42)
                                          : Theme.alpha(Theme.onSurface, 0.08)

                            Text {
                                id: chipLabel
                                anchors.centerIn: parent
                                text: modelData.name
                                color: chip.selected ? Theme.primary
                                                     : Theme.onSurfaceVariant
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontXs
                                font.weight: chip.selected ? Font.DemiBold
                                                           : Font.Medium
                            }

                            MouseArea {
                                id: chipTouch
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: page.editMonitor = modelData.name
                            }
                        }
                    }
                }

                Text {
                    x: 14
                    width: parent.width - 28
                    topPadding: 10
                    bottomPadding: 10
                    text: "Each display has its own visualizer. Turn it on for one "
                          + "display without changing the others."
                    color: Theme.outlineVariant
                    wrapMode: Text.Wrap
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.uiHint
                    lineHeight: 1.35
                }

                Item { width: 1; height: 4 }
            }
        }

        // Selected display ----------------------------------------------
        Card {
            visible: page.editMonitor !== ""

            Column {
                width: parent.width

                Item {
                    width: parent.width
                    height: 40

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 7
                        text: page.editMonitor.toUpperCase()
                        color: Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.uiHeading
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }
                }

                SettingRow {
                    width: parent.width
                    label: "Show on this display"
                    description: "Draw the Cava visualizer on this display's wallpaper"

                    Toggle {
                        checked: page.on
                        accessibleName: "Show the desktop visualizer on "
                                        + page.editMonitor
                        onToggled: function (checked) {
                            page.setEnabled(checked);
                        }
                    }
                }

                Rule { visible: page.on }

                Column {
                    width: parent.width
                    visible: page.on

                    SettingRow {
                        width: parent.width
                        label: "CAVA bands"
                        description: "Band count; the cava feed provides 128"

                        SettingsStepper {
                            value: page.cfg.bars
                            minimum: 8
                            maximum: 128
                            step: 2
                            onMoved: function (value) {
                                page.update("bars", value);
                            }
                        }
                    }

                    Rule { }

                    SettingRow {
                        width: parent.width
                        label: "Height"
                        description: "Maximum visualizer height"

                        SettingsStepper {
                            value: page.cfg.height
                            minimum: 8
                            maximum: 320
                            step: 2
                            suffix: " px"
                            onMoved: function (value) {
                                page.update("height", value);
                            }
                        }
                    }

                    Rule { }

                    SettingRow {
                        width: parent.width
                        label: "Style"

                        SettingsSelect {
                            panel: page.panel
                            options: [
                                { value: "bars", label: "Bars" },
                                { value: "wave", label: "Wave" }
                            ]
                            value: page.cfg.style
                            onSelected: function (value) {
                                page.update("style", value);
                            }
                        }
                    }

                    Rule { }

                    SettingRow {
                        width: parent.width
                        label: "Full width"
                        description: "Stretch across the display inside the side margins"

                        Toggle {
                            checked: page.cfg.fullWidth
                            accessibleName: "Full width on " + page.editMonitor
                            onToggled: function (checked) {
                                page.update("fullWidth", checked);
                            }
                        }
                    }

                    Rule { visible: page.cfg.fullWidth }

                    SettingRow {
                        width: parent.width
                        visible: page.cfg.fullWidth
                        label: "Side margin"
                        description: "Gap between the visualizer and the left and right edges"

                        SettingsStepper {
                            value: page.cfg.sideMargin
                            minimum: 0
                            maximum: 400
                            step: 2
                            suffix: " px"
                            onMoved: function (value) {
                                page.update("sideMargin", value);
                            }
                        }
                    }

                    Rule { visible: !page.cfg.fullWidth }

                    SettingRow {
                        width: parent.width
                        visible: !page.cfg.fullWidth
                        label: "Bar width"
                        description: "Width of each visualizer bar"

                        SettingsStepper {
                            value: page.cfg.barWidth
                            minimum: 2
                            maximum: 80
                            step: 1
                            suffix: " px"
                            onMoved: function (value) {
                                page.update("barWidth", value);
                            }
                        }
                    }

                    Rule { }

                    SettingRow {
                        width: parent.width
                        label: "Bottom margin"
                        description: "Gap between the visualizer and the bottom edge"

                        SettingsStepper {
                            value: page.cfg.margin
                            minimum: 0
                            maximum: 500
                            step: 2
                            suffix: " px"
                            onMoved: function (value) {
                                page.update("margin", value);
                            }
                        }
                    }

                    Rule { }

                    SettingRow {
                        width: parent.width
                        label: "Mirrored"

                        Toggle {
                            checked: page.cfg.mirrored
                            accessibleName: "Mirror the visualizer on " + page.editMonitor
                            onToggled: function (checked) {
                                page.update("mirrored", checked);
                            }
                        }
                    }

                    Rule { }

                    SettingRow {
                        width: parent.width
                        label: "Reversed"

                        Toggle {
                            checked: page.cfg.reversed
                            accessibleName: "Reverse the visualizer on " + page.editMonitor
                            onToggled: function (checked) {
                                page.update("reversed", checked);
                            }
                        }
                    }

                    Rule { }

                    SettingRow {
                        width: parent.width
                        label: "Centred"
                        description: "Grow around the middle instead of up from the bottom"

                        Toggle {
                            checked: page.cfg.centered
                            accessibleName: "Centre the visualizer on " + page.editMonitor
                            onToggled: function (checked) {
                                page.update("centered", checked);
                            }
                        }
                    }

                    Rule { }

                    SettingRow {
                        width: parent.width
                        label: "Show when idle"

                        Toggle {
                            checked: page.cfg.showWhenIdle
                            accessibleName: "Show the visualizer when idle on "
                                            + page.editMonitor
                            onToggled: function (checked) {
                                page.update("showWhenIdle", checked);
                            }
                        }
                    }
                }

                Item { width: 1; height: 6 }
            }
        }

        Text {
            width: page.width
            visible: page.screens.length === 0
            text: "No displays reported yet."
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.uiHint
        }
    }
}
