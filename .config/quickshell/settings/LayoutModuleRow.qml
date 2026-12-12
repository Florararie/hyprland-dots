import QtQuick
import "../bar/BarLayout.js" as BarLayout
import "../core"
import "../bar"
import "../components"

// One module entry inside a LayoutZoneCard: drag handle, per-instance
// controls and the optional per-instance options panel.
Rectangle {
    id: moduleRow

    required property var editor
    required property string zone
    required property var entry
    // Supplied by the Repeater in LayoutZoneCard.
    required property int index

    readonly property string moduleType: entry.type
    readonly property bool optionsOpen: editor.openOptions === entry.id
    readonly property bool hasOptions: BarLayout.hasOptions(moduleType)
    readonly property bool hasOverrides: {
        var schema = BarLayout.optionSchema(moduleType);
        for (var i = 0; i < schema.length; i++) {
            if (BarLayout.hasOption(entry, schema[i].key))
                return true;
        }
        return false;
    }
    readonly property bool isDragged: editor.dragging
                                     && editor.dragZone === zone
                                     && editor.dragFrom === index
    readonly property bool isDropTarget: editor.dragging
                                         && editor.dragZone === zone
                                         && editor.dragTo === index
                                         && editor.dragFrom !== index
    readonly property bool isGroup: moduleType === "group"
    readonly property var groupChildren: entry.children || []
    property bool addingGroupChild: false

    onOptionsOpenChanged: {
        if (!optionsOpen)
            return;
        Qt.callLater(function () { editor.optionsOpened(optionPanel); });
    }

    width: parent ? parent.width : 0
    // Trailing padding under the open options panel keeps it visually separate
    // from the next module row instead of sitting flush against it.
    height: optionsOpen ? optionPanel.y + optionPanel.height + 10
          : isGroup ? groupPanel.y + groupPanel.height + 10
          : 36
    radius: 8

    color: isDropTarget
           ? Theme.alpha(Theme.primary, 0.13)
           : dragTouch.containsMouse && !editor.dragging
             ? Theme.alpha(Theme.onSurface, 0.055)
             : Theme.alpha(Theme.onSurface, 0.025)
    border.width: isDragged ? 1 : 0
    border.color: Theme.alpha(Theme.primary, 0.55)
    opacity: isDragged ? 0.5 : 1

    Behavior on color { ColorAnimation { duration: Theme.animFast } }
    Behavior on opacity { NumberAnimation { duration: Theme.animFast } }

    // Insertion marker: above when moving up, below when moving down, so the
    // drop position is unambiguous.
    Rectangle {
        visible: moduleRow.isDropTarget
        z: 5
        width: parent.width
        height: 2
        radius: 1
        color: Theme.primary
        y: moduleRow.index > editor.dragFrom ? parent.height + 2 : -4

        Rectangle {
            width: 5
            height: 5
            radius: 2.5
            color: Theme.primary
            anchors.verticalCenter: parent.verticalCenter
            x: -2
        }
    }

    MouseArea {
        id: dragTouch
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: dragTouch.pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        onPressed: function (mouse) {
            var point = dragTouch.mapToItem(null, mouse.x, mouse.y);
            editor.beginDrag(moduleRow.zone, moduleRow.index,
                             point.x, point.y,
                             editor.moduleLabel(moduleRow.entry));
        }
        onPositionChanged: function (mouse) {
            if (!dragTouch.pressed)
                return;
            var point = dragTouch.mapToItem(null, mouse.x, mouse.y);
            editor.updateDrag(point.x, point.y);
        }
        onReleased: editor.endDrag()
        onCanceled: editor.endDrag()
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 9
        anchors.top: parent.top
        anchors.topMargin: 12
        text: "\uf0c9"
        color: Theme.outlineVariant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(11)
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 26
        anchors.top: parent.top
        anchors.topMargin: 12
        width: 140
        text: editor.moduleLabel(moduleRow.entry)
        color: Theme.onSurface
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSm
        font.weight: Font.Medium
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 172
        anchors.top: parent.top
        anchors.topMargin: 12
        text: BarLayout.catalogEntry(moduleRow.moduleType).hint
              + (moduleRow.hasOverrides ? " · overridden" : "")
        color: moduleRow.hasOverrides ? Theme.secondary : Theme.outlineVariant
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.uiHint
        width: Math.max(0, parent.width - 172 - controls.width - 12)
    }

    Row {
        id: controls
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.top: parent.top
        anchors.topMargin: 4
        spacing: 2

        LayoutMiniStepper {
            anchors.verticalCenter: parent.verticalCenter
            visible: moduleRow.moduleType === "space"
            caption: "width"
            value: moduleRow.entry.width || 12
            minimum: 2
            maximum: 80
            onMoved: editor.settings.updateModule(
                editor.editMonitor, moduleRow.zone,
                moduleRow.index, { "width": value })
        }

        LayoutMiniStepper {
            anchors.verticalCenter: parent.verticalCenter
            visible: moduleRow.moduleType === "divider"
                     || moduleRow.moduleType === "separator"
            caption: "height"
            value: moduleRow.entry.height
                   || (moduleRow.moduleType === "separator" ? 16 : 20)
            minimum: 8
            maximum: 40
            onMoved: editor.settings.updateModule(
                editor.editMonitor, moduleRow.zone,
                moduleRow.index, { "height": value })
        }

        LayoutMiniStepper {
            anchors.verticalCenter: parent.verticalCenter
            visible: moduleRow.moduleType !== "space"
                     && moduleRow.moduleType !== "divider"
                     && moduleRow.moduleType !== "separator"
            caption: "gap"
            value: moduleRow.entry.gap || 0
            minimum: 0
            maximum: 80
            onMoved: editor.settings.updateModule(
                editor.editMonitor, moduleRow.zone,
                moduleRow.index, { "gap": value })
        }

        BarButton {
            anchors.verticalCenter: parent.verticalCenter
            icon: "\uf013"
            iconSize: 10
            horizontalPadding: 5
            active: moduleRow.optionsOpen
            visible: moduleRow.hasOptions && !moduleRow.isGroup
            accessibleName: "Module options"
            onClicked: editor.openOptions = moduleRow.optionsOpen
                       ? "" : moduleRow.entry.id

            Rectangle {
                visible: moduleRow.hasOverrides && !moduleRow.optionsOpen
                width: 5
                height: 5
                radius: 2.5
                color: Theme.secondary
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: 3
                anchors.rightMargin: 4
            }
        }

        BarButton {
            anchors.verticalCenter: parent.verticalCenter
            label: "★"
            horizontalPadding: 4
            labelSize: Theme.fontXs
            visible: !moduleRow.isGroup
            onClicked: editor.settings.saveWidget(
                editor.editMonitor, moduleRow.zone, moduleRow.index)
        }

        BarButton {
            anchors.verticalCenter: parent.verticalCenter
            label: "✕"
            horizontalPadding: 4
            labelSize: Theme.fontXs
            onClicked: editor.settings.removeModule(
                editor.editMonitor, moduleRow.zone, moduleRow.index)
        }
    }

    // Group children -------------------------------------------------------
    Rectangle {
        id: groupPanel
        visible: moduleRow.isGroup
        x: 8
        y: 42
        width: parent.width - 16
        height: moduleRow.isGroup ? groupColumn.implicitHeight + 20 : 0
        radius: 8
        color: Theme.overlay(0.02)
        border.width: 1
        border.color: Theme.overlay(0.05)

        Column {
            id: groupColumn
            x: 10
            y: 9
            width: parent.width - 20
            spacing: 4

            Text {
                width: parent.width
                visible: moduleRow.groupChildren.length === 0
                text: "Empty group — add a module below."
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }

            Repeater {
                model: moduleRow.groupChildren

                delegate: Item {
                    id: groupChildRow
                    required property var modelData
                    required property int index

                    width: groupColumn.width
                    height: 26

                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        color: childTouch.containsMouse
                               ? Theme.overlay(0.045)
                               : "transparent"
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(0, parent.width - 76)
                        text: editor.moduleLabel(groupChildRow.modelData)
                        color: Theme.onSurfaceVariant
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 2
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        Text {
                            text: "↑"
                            color: upTouch.containsMouse ? Theme.primary : Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs

                            MouseArea {
                                id: upTouch
                                anchors.fill: parent
                                anchors.margins: -4
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: editor.settings.moveGroupChild(
                                    editor.editMonitor, moduleRow.zone,
                                    moduleRow.index, groupChildRow.index,
                                    groupChildRow.index - 1)
                            }
                        }

                        Text {
                            text: "↓"
                            color: downTouch.containsMouse ? Theme.primary : Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs

                            MouseArea {
                                id: downTouch
                                anchors.fill: parent
                                anchors.margins: -4
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: editor.settings.moveGroupChild(
                                    editor.editMonitor, moduleRow.zone,
                                    moduleRow.index, groupChildRow.index,
                                    groupChildRow.index + 1)
                            }
                        }

                        Text {
                            text: "✕"
                            color: childRemoveTouch.containsMouse ? Theme.primary : Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs

                            MouseArea {
                                id: childRemoveTouch
                                anchors.fill: parent
                                anchors.margins: -4
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: editor.settings.removeGroupChild(
                                    editor.editMonitor, moduleRow.zone,
                                    moduleRow.index, groupChildRow.index)
                            }
                        }
                    }

                    MouseArea {
                        id: childTouch
                        anchors.fill: parent
                        anchors.rightMargin: 70
                        hoverEnabled: true
                        z: -1
                    }
                }
            }

            Text {
                text: moduleRow.addingGroupChild ? "Done" : "+ Add module"
                color: addChildTouch.containsMouse ? Theme.primary : Theme.secondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs

                MouseArea {
                    id: addChildTouch
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: moduleRow.addingGroupChild = !moduleRow.addingGroupChild
                }
            }

            Flow {
                width: parent.width
                spacing: 4
                visible: moduleRow.addingGroupChild

                Repeater {
                    model: BarLayout.catalog.filter(function (entry) {
                        return BarLayout.canGroup(entry.type);
                    })

                    delegate: Rectangle {
                        id: groupAddChip
                        required property var modelData

                        implicitWidth: groupAddText.implicitWidth + 16
                        height: 24
                        radius: 6
                        color: groupAddTouch.containsMouse
                               ? Theme.alpha(Theme.primary, 0.16)
                               : Theme.overlay(0.03)
                        border.width: 1
                        border.color: Theme.overlay(0.06)

                        Text {
                            id: groupAddText
                            anchors.centerIn: parent
                            text: groupAddChip.modelData.label
                            color: groupAddTouch.containsMouse ? Theme.primary : Theme.onSurfaceVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                        }

                        MouseArea {
                            id: groupAddTouch
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: editor.settings.addGroupChild(
                                editor.editMonitor, moduleRow.zone,
                                moduleRow.index, groupAddChip.modelData.type)
                        }
                    }
                }
            }
        }
    }

    // Per-instance options ------------------------------------------------
    Rectangle {
        id: optionPanel
        visible: moduleRow.optionsOpen
        x: 8
        y: 42
        width: parent.width - 16
        height: optionColumn.implicitHeight + 28
        radius: 8
        color: Theme.alpha(Theme.onSurface, 0.03)
        border.width: 1
        border.color: Theme.alpha(Theme.primary, 0.2)

        Column {
            id: optionColumn
            x: 12
            y: 10
            width: parent.width - 24
            spacing: 7

            Repeater {
                model: BarLayout.optionSchema(moduleRow.moduleType)

                delegate: Item {
                    id: optionRow
                    required property var modelData
                    readonly property var option: modelData

                    width: optionColumn.width
                    height: 30

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: 190
                        text: optionRow.option.label
                        color: Theme.onSurfaceVariant
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.uiBody
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        visible: optionRow.option.type === "choice"

                        Repeater {
                            model: optionRow.option.choices

                            delegate: Rectangle {
                                id: optionChip
                                required property var modelData
                                readonly property bool selected:
                                    BarLayout.optionValue(moduleRow.entry,
                                                          moduleRow.moduleType,
                                                          optionRow.option.key)
                                    === modelData.value

                                width: optionChipText.implicitWidth + 18
                                height: 26
                                radius: 6
                                color: optionChip.selected
                                       ? Theme.alpha(Theme.primary, 0.16)
                                       : optionChipTouch.containsMouse
                                         ? Theme.alpha(Theme.onSurface, 0.07)
                                         : Theme.alpha(Theme.onSurface, 0.03)
                                border.width: 1
                                border.color: optionChip.selected
                                              ? Theme.alpha(Theme.primary, 0.42)
                                              : Theme.alpha(Theme.onSurface, 0.07)

                                Text {
                                    id: optionChipText
                                    anchors.centerIn: parent
                                    text: optionChip.modelData.label
                                    color: optionChip.selected ? Theme.primary : Theme.onSurfaceVariant
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.uiBody
                                }

                                MouseArea {
                                    id: optionChipTouch
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: editor.settings.updateModuleOption(
                                        editor.editMonitor, moduleRow.zone,
                                        moduleRow.index, optionRow.option.key,
                                        optionChip.modelData.value)
                                }
                            }
                        }
                    }

                    Toggle {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        visible: optionRow.option.type === "bool"
                        checked: BarLayout.optionValue(moduleRow.entry,
                                                       moduleRow.moduleType,
                                                       optionRow.option.key)
                        onToggled: function (checked) {
                            editor.settings.updateModuleOption(
                                editor.editMonitor, moduleRow.zone,
                                moduleRow.index, optionRow.option.key,
                                checked);
                        }
                    }

                    LayoutMiniStepper {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        visible: optionRow.option.type === "int"
                        caption: ""
                        value: optionRow.option.type === "int"
                               ? BarLayout.optionValue(moduleRow.entry,
                                                       moduleRow.moduleType,
                                                       optionRow.option.key)
                               : 0
                        minimum: optionRow.option.min !== undefined
                                 ? optionRow.option.min : 0
                        maximum: optionRow.option.max !== undefined
                                 ? optionRow.option.max : 100
                        step: optionRow.option.step !== undefined
                              ? optionRow.option.step : 1
                        onMoved: editor.settings.updateModuleOption(
                            editor.editMonitor, moduleRow.zone,
                            moduleRow.index, optionRow.option.key, value)
                    }
                }
            }

            Row {
                width: parent.width
                spacing: 14

                Text {
                    text: "Save as preset"
                    color: widgetTouch.containsMouse ? Theme.primary : Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs

                    MouseArea {
                        id: widgetTouch
                        anchors.fill: parent
                        anchors.margins: -4
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            editor.settings.saveWidget(
                                editor.editMonitor, moduleRow.zone,
                                moduleRow.index);
                            editor.openOptions = "";
                        }
                    }
                }

                Text {
                    visible: moduleRow.hasOverrides
                    text: "Reset overrides"
                    color: resetTouch.containsMouse ? Theme.primary : Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs

                    MouseArea {
                        id: resetTouch
                        anchors.fill: parent
                        anchors.margins: -4
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: editor.settings.resetModuleOptions(
                            editor.editMonitor, moduleRow.zone, moduleRow.index)
                    }
                }
            }
        }
    }
}
