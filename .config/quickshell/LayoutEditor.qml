import QtQuick
import Quickshell
import "BarLayout.js" as BarLayout

// Per-monitor layout editor used by the settings window. Zone and module
// rendering live in LayoutZoneCard/LayoutModuleRow; this file owns the
// editing state, the monitor picker and the drag ghost.
Item {
    id: root

    required property SettingsStore settings
    property string editMonitor: ""
    property bool addingLeft: false
    property bool addingCenter: false
    property bool addingRight: false
    property string openOptions: ""

    property bool dragging: false
    property string dragZone: ""
    property int dragFrom: -1
    property int dragTo: -1
    property real dragStartY: 0
    property string dragLabel: ""
    property real dragSceneX: 0
    property real dragSceneY: 0

    readonly property point dragPoint: root.mapFromItem(null, dragSceneX, dragSceneY)

    readonly property var screens: Quickshell.screens
    readonly property var layout: settings.layoutFor(editMonitor)
    readonly property bool isDefault: editMonitor === ""
    readonly property bool hasOverride: editMonitor !== ""
                                        && settings.hasOverride(editMonitor)

    implicitHeight: column.implicitHeight

    function moduleLabel(entry) {
        if (entry && entry.type === "custom") {
            for (var i = 0; i < root.settings.customModules.length; i++) {
                if (root.settings.customModules[i].id === entry.customId)
                    return root.settings.customModules[i].label;
            }
            return "Custom module";
        }
        return BarLayout.label(entry ? entry.type : "");
    }

    function monitorLabel(name) {
        return name === "" ? "All monitors" : name;
    }

    function zoneLabel(zone) {
        return zone === "left" ? "Left" : zone === "center" ? "Center" : "Right";
    }

    function beginDrag(zone, index, sceneX, sceneY, label) {
        root.openOptions = "";
        root.dragging = true;
        root.dragZone = zone;
        root.dragFrom = index;
        root.dragTo = index;
        root.dragStartY = sceneY;
        root.dragSceneX = sceneX;
        root.dragSceneY = sceneY;
        root.dragLabel = label;
    }

    function updateDrag(sceneX, sceneY) {
        if (!root.dragging)
            return;
        root.dragSceneX = sceneX;
        root.dragSceneY = sceneY;
        var list = root.layout[root.dragZone] || [];
        // Rows are 36 px tall with 6 px spacing.
        var delta = Math.round((sceneY - root.dragStartY) / 42);
        root.dragTo = Math.max(0, Math.min(list.length - 1,
                                           root.dragFrom + delta));
    }

    function endDrag() {
        if (root.dragging && root.dragTo !== root.dragFrom)
            root.settings.moveModuleTo(root.editMonitor, root.dragZone,
                                       root.dragFrom, root.dragTo);
        root.dragging = false;
        root.dragZone = "";
        root.dragFrom = -1;
        root.dragTo = -1;
        root.dragLabel = "";
    }

    function addType(zone, type) {
        settings.addModule(editMonitor, zone, type);
        if (zone === "left")
            root.addingLeft = false;
        else if (zone === "center")
            root.addingCenter = false;
        else
            root.addingRight = false;
    }

    Column {
        id: column
        width: parent.width
        spacing: 12

        Text {
            width: parent.width
            text: "Each monitor can have its own modules, or share the default layout. "
                  + "Drag a module row up or down to reorder it inside its zone."
            color: Theme.onSurfaceVariant
            wrapMode: Text.Wrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
            lineHeight: 1.25
        }

        // Monitor picker -------------------------------------------------
        Flow {
            width: parent.width
            spacing: 6

            Repeater {
                model: {
                    var names = [""];
                    for (var i = 0; i < root.screens.length; i++)
                        names.push(root.screens[i].name);
                    return names;
                }

                delegate: Rectangle {
                    id: monitorChip
                    required property var modelData
                    readonly property bool selected: root.editMonitor === modelData
                    readonly property bool override: modelData !== ""
                                                     && root.settings.hasOverride(modelData)

                    implicitWidth: chipLabel.implicitWidth + 24
                    height: 30
                    radius: 8
                    color: selected
                           ? Theme.alpha(Theme.primary, 0.16)
                           : chipTouch.containsMouse
                             ? Theme.alpha(Theme.onSurface, 0.06)
                             : "transparent"
                    border.width: 1
                    border.color: selected
                                  ? Theme.alpha(Theme.primary, 0.42)
                                  : Theme.alpha(Theme.onSurface, 0.08)

                    Text {
                        id: chipLabel
                        anchors.centerIn: parent
                        text: modelData === "" ? "Default" : modelData
                              + (monitorChip.override ? " *" : "")
                        color: monitorChip.selected ? Theme.primary : Theme.onSurfaceVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.weight: monitorChip.selected ? Font.DemiBold : Font.Medium
                    }

                    MouseArea {
                        id: chipTouch
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.editMonitor = modelData
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: 18
            visible: !root.isDefault

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: root.hasOverride
                      ? "Using a custom layout for " + root.editMonitor
                      : "Using the default layout. Changes here only affect "
                        + root.editMonitor + "."
                color: root.hasOverride ? Theme.success : Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: root.hasOverride
                text: "Use default"
                color: resetTouch.containsMouse ? Theme.primary : Theme.onSurfaceVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs

                MouseArea {
                    id: resetTouch
                    anchors.fill: parent
                    anchors.margins: -6
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.settings.clearOverride(root.editMonitor)
                }
            }
        }

        // Zones ----------------------------------------------------------
        Repeater {
            model: ["left", "center", "right"]

            delegate: LayoutZoneCard {
                required property var modelData

                editor: root
                zone: modelData
            }
        }

        // Saved widgets --------------------------------------------------
        Column {
            width: parent.width
            spacing: 6
            visible: root.settings.widgets.length > 0

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.alpha(Theme.onSurface, 0.06)
            }

            Text {
                text: "SAVED WIDGETS"
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }

            Text {
                width: parent.width
                text: "Add one from any zone's + Add menu. Each insert is a new "
                      + "independent module you can configure or remove on its own."
                color: Theme.outlineVariant
                wrapMode: Text.Wrap
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }

            Flow {
                width: parent.width
                spacing: 5

                Repeater {
                    model: root.settings.widgets

                    delegate: Rectangle {
                        id: widgetChip
                        required property var modelData

                        implicitWidth: widgetChipLabel.implicitWidth + 34
                        height: 28
                        radius: 7
                        color: Theme.alpha(Theme.onSurface, 0.035)
                        border.width: 1
                        border.color: Theme.alpha(Theme.onSurface, 0.08)

                        Text {
                            id: widgetChipLabel
                            anchors.left: parent.left
                            anchors.leftMargin: 9
                            anchors.verticalCenter: parent.verticalCenter
                            text: "★ " + widgetChip.modelData.label
                            color: Theme.onSurfaceVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: "✕"
                            color: widgetRemoveTouch.containsMouse ? Theme.primary : Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs

                            MouseArea {
                                id: widgetRemoveTouch
                                anchors.fill: parent
                                anchors.margins: -6
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.settings.removeWidget(
                                    widgetChip.modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }

    // Drag ghost ----------------------------------------------------------
    Rectangle {
        id: dragGhost
        visible: root.dragging
        z: 100
        width: Math.min(210, root.width)
        height: 42
        radius: 9
        color: Theme.alpha(Theme.background, 0.98)
        border.width: 1
        border.color: Theme.alpha(Theme.primary, 0.55)
        opacity: visible ? 0.97 : 0

        x: Theme.clamp(root.dragPoint.x + 16, 4, Math.max(4, root.width - width - 4))
        y: Theme.clamp(root.dragPoint.y - height / 2, 0,
                       Math.max(0, root.height - height))

        Row {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "\uf0c9"
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Text {
                    text: root.dragLabel
                    color: Theme.onSurface
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    font.weight: Font.Medium
                }

                Text {
                    text: "Release to place"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: 9
                }
            }
        }
    }
}
