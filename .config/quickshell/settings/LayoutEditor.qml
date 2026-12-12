import QtQuick
import Quickshell
import "../bar/BarLayout.js" as BarLayout
import "../core"
import "../services"

// Per-monitor layout editor used by the settings window. Zone and module
// rendering live in LayoutZoneCard/LayoutModuleRow; this file owns the
// editing state, the monitor picker and the drag ghost.
Item {
    id: root

    required property SettingsStore settings
    // Settings window, used by the parent selector's dropdown overlay.
    property var panel: null
    property string editMonitor: ""
    property bool addingLeft: false
    property bool addingCenter: false
    property bool addingRight: false
    property string openOptions: ""
    property bool namingPreset: false
    property string presetName: ""

    property bool dragging: false
    property string dragZone: ""
    property string dragOverZone: ""
    property int dragFrom: -1
    property int dragTo: -1
    property real dragStartY: 0
    property string dragLabel: ""
    property real dragSceneX: 0
    property real dragSceneY: 0
    // Zone cards register themselves so a drop outside the source zone can
    // find its target.
    property var zoneCards: []

    // Lets the settings window scroll a freshly expanded option panel into
    // view instead of leaving it clipped by the footer.
    signal optionsOpened(var row)

    readonly property point dragPoint: root.mapFromItem(null, dragSceneX, dragSceneY)

    readonly property var screens: Quickshell.screens
    readonly property var layout: settings.layoutFor(editMonitor)
    readonly property bool isDefault: editMonitor === ""
    readonly property bool hasOverride: editMonitor !== ""
                                        && settings.hasOverride(editMonitor)
    readonly property var overrideData: editMonitor !== "" && settings.monitorLayouts
                                         ? settings.monitorLayouts[editMonitor] : null
    readonly property bool inherits: !!(root.overrideData
                                        && root.overrideData.extends)
    // "*" is the default layout; a monitor name is another override. A full
    // override without `extends` has no parent yet and shows as custom. A
    // parent whose override was removed resolves to the default layout, so
    // the selector reports that instead of a stale monitor name.
    readonly property string currentParent: {
        if (!root.overrideData)
            return "*";
        var parent = root.overrideData.extends;
        if (typeof parent !== "string" || parent === "")
            return "__custom__";
        if (parent !== "*" && !root.settings.hasOverride(parent))
            return "*";
        return parent;
    }
    // Default first, then every other monitor with an override. Monitors that
    // would close an inheritance loop are left out.
    readonly property var parentOptions: {
        var out = [];
        if (!root.hasOverride)
            return out;
        if (!root.inherits)
            out.push({ "value": "__custom__", "label": "Custom layout (full copy)" });
        out.push({ "value": "*", "label": "Default layout" });
        var names = [];
        for (var name in root.settings.monitorLayouts)
            names.push(name);
        names.sort();
        for (var i = 0; i < names.length; i++) {
            if (names[i] === root.editMonitor)
                continue;
            if (root.settings.wouldCycle(root.editMonitor, names[i]))
                continue;
            out.push({ "value": names[i], "label": names[i] });
        }
        return out;
    }

    implicitHeight: column.implicitHeight

    function moduleLabel(entry) {
        if (entry && entry.type === "group") {
            var count = entry.children ? entry.children.length : 0;
            return count === 0 ? "Group"
                               : "Group · " + count
                                 + (count === 1 ? " module" : " modules");
        }
        if (entry && entry.type === "custom") {
            for (var i = 0; i < root.settings.customModules.length; i++) {
                if (root.settings.customModules[i].id === entry.customId)
                    return root.settings.customModules[i].label;
            }
            return "Custom module";
        }
        return BarLayout.label(entry ? entry.type : "");
    }

    function zoneLabel(zone) {
        return zone === "left" ? "Left" : zone === "center" ? "Center" : "Right";
    }

    function registerZone(zone, card) {
        if (root.zoneCards.indexOf(card) === -1)
            root.zoneCards.push(card);
    }

    function zoneAt(sceneX, sceneY) {
        for (var i = 0; i < root.zoneCards.length; i++) {
            var card = root.zoneCards[i];
            if (card && card.containsScene(sceneX, sceneY))
                return card.zone;
        }
        return "";
    }

    function beginDrag(zone, index, sceneX, sceneY, label) {
        root.openOptions = "";
        root.dragging = true;
        root.dragZone = zone;
        root.dragOverZone = "";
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
        var over = root.zoneAt(sceneX, sceneY);
        if (over !== "" && over !== root.dragZone) {
            root.dragOverZone = over;
            return;
        }
        root.dragOverZone = "";
        var list = root.layout[root.dragZone] || [];
        // Rows are 36 px tall with 6 px spacing.
        var delta = Math.round((sceneY - root.dragStartY) / 42);
        root.dragTo = Math.max(0, Math.min(list.length - 1,
                                           root.dragFrom + delta));
    }

    function endDrag() {
        if (root.dragging) {
            if (root.dragOverZone !== "" && root.dragOverZone !== root.dragZone) {
                // Cross-zone drops append, matching the Add menu.
                root.settings.moveModuleBetween(root.editMonitor, root.dragZone,
                                                root.dragFrom, root.dragOverZone);
            } else if (root.dragTo !== root.dragFrom) {
                root.settings.moveModuleTo(root.editMonitor, root.dragZone,
                                           root.dragFrom, root.dragTo);
            }
        }
        root.dragging = false;
        root.dragZone = "";
        root.dragOverZone = "";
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
                  + "Drag a module row up or down to reorder it inside its zone, "
                  + "or onto another zone to move it there."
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

        Column {
            width: parent.width
            spacing: 8
            visible: !root.isDefault

            Item {
                width: parent.width
                height: root.hasOverride ? 32 : 0
                visible: root.hasOverride

                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Inherits"
                        color: Theme.onSurfaceVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }

                    SettingsSelect {
                        panel: root.panel
                        width: 190
                        options: root.parentOptions
                        value: root.currentParent
                        placeholder: "Default layout"
                        onSelected: function (value) {
                            root.settings.setLayoutParent(root.editMonitor, value);
                        }
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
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

            Text {
                width: parent.width
                text: !root.hasOverride
                      ? "Using the default layout. Changes here only affect "
                        + root.editMonitor + "."
                      : root.inherits
                        ? "Custom zones for " + root.editMonitor + "; the rest follow "
                          + (root.currentParent === "*"
                             ? "the default layout."
                             : root.currentParent + "'s layout.")
                        : "Using a full custom layout for " + root.editMonitor
                          + "; choose a parent to store only the zones you change."
                color: root.hasOverride ? Theme.success : Theme.outlineVariant
                wrapMode: Text.Wrap
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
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

        // Layout presets --------------------------------------------------
        Column {
            width: parent.width
            spacing: 6

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.overlay(0.06)
            }

            Item {
                width: parent.width
                height: 22

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "LAYOUT PRESETS"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1
                }

                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.namingPreset ? "Cancel" : "+ Save current layout"
                    color: presetActionTouch.containsMouse
                           ? Theme.primary : Theme.onSurfaceVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs

                    MouseArea {
                        id: presetActionTouch
                        anchors.fill: parent
                        anchors.margins: -5
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.namingPreset) {
                                root.namingPreset = false;
                                root.presetName = "";
                            } else {
                                root.presetName = "";
                                root.namingPreset = true;
                            }
                        }
                    }
                }
            }

            Text {
                width: parent.width
                visible: !root.namingPreset
                text: root.settings.layoutPresets.length === 0
                      ? "No presets yet. Save the layout you are editing to reuse it here or on another monitor."
                      : "Click a preset to apply it to "
                        + (root.isDefault ? "the default layout." : root.editMonitor + "'s layout.")
                color: Theme.outlineVariant
                wrapMode: Text.Wrap
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }

            Row {
                width: parent.width
                spacing: 8
                visible: root.namingPreset

                Rectangle {
                    width: Math.max(80, parent.width - savePresetText.width
                                    - cancelPresetText.width - 28)
                    height: 30
                    radius: 8
                    color: Theme.overlay(0.035)
                    border.width: 1
                    border.color: presetInput.activeFocus
                                  ? Theme.alpha(Theme.primary, 0.4)
                                  : Theme.overlay(0.08)

                    TextInput {
                        id: presetInput
                        anchors.fill: parent
                        anchors.leftMargin: 9
                        anchors.rightMargin: 9
                        verticalAlignment: TextInput.AlignVCenter
                        text: root.presetName
                        color: Theme.onSurface
                        selectionColor: Theme.secondary
                        selectedTextColor: Theme.background
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.uiBody
                        clip: true
                        selectByMouse: true
                        onTextChanged: root.presetName = text
                        onAccepted: {
                            root.settings.saveLayoutPreset(presetInput.text, root.editMonitor);
                            root.namingPreset = false;
                            root.presetName = "";
                        }
                        Keys.onEscapePressed: {
                            root.namingPreset = false;
                            root.presetName = "";
                        }
                        onVisibleChanged: if (visible) forceActiveFocus()
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 9
                        visible: presetInput.text === "" && !presetInput.activeFocus
                        text: "Preset name"
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.uiBody
                    }
                }

                Text {
                    id: savePresetText
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Save"
                    color: savePresetTouch.containsMouse ? Theme.primary : Theme.onSurface
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.uiBody

                    MouseArea {
                        id: savePresetTouch
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.settings.saveLayoutPreset(presetInput.text, root.editMonitor);
                            root.namingPreset = false;
                            root.presetName = "";
                        }
                    }
                }

                Text {
                    id: cancelPresetText
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Cancel"
                    color: cancelPresetTouch.containsMouse ? Theme.primary : Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.uiBody

                    MouseArea {
                        id: cancelPresetTouch
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.namingPreset = false;
                            root.presetName = "";
                        }
                    }
                }
            }

            Flow {
                width: parent.width
                spacing: 5
                visible: !root.namingPreset && root.settings.layoutPresets.length > 0

                Repeater {
                    model: root.settings.layoutPresets

                    delegate: Rectangle {
                        id: presetChip
                        required property var modelData

                        implicitWidth: presetChipLabel.implicitWidth + 42
                        height: 28
                        radius: 7
                        color: presetTouch.containsMouse
                               ? Theme.alpha(Theme.primary, 0.12)
                               : Theme.overlay(0.03)
                        border.width: 1
                        border.color: presetTouch.containsMouse
                                      ? Theme.alpha(Theme.primary, 0.35)
                                      : Theme.overlay(0.07)

                        Text {
                            id: presetChipLabel
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth,
                                            presetChip.width - 44)
                            text: presetChip.modelData.name
                            color: Theme.onSurfaceVariant
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 9
                            anchors.verticalCenter: parent.verticalCenter
                            text: "✕"
                            color: presetRemoveTouch.containsMouse
                                   ? Theme.primary : Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs

                            MouseArea {
                                id: presetRemoveTouch
                                anchors.fill: parent
                                anchors.margins: -6
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.settings.removeLayoutPreset(
                                    presetChip.modelData.id)
                            }
                        }

                        MouseArea {
                            id: presetTouch
                            anchors.fill: parent
                            anchors.rightMargin: 26
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.settings.applyLayoutPreset(
                                presetChip.modelData.id, root.editMonitor)
                        }
                    }
                }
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
                font.pixelSize: Theme.fontSize(11)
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
                    font.pixelSize: Theme.fontSize(9)
                }
            }
        }
    }
}
