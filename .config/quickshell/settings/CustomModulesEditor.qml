import QtQuick
import "../core"
import "../services"
import "../bar"
import "../components"

// Editor for user-defined shell-command modules. Definitions live in
// settings.customModules and are added to the bar from a zone's + Add menu.
Column {
    id: root

    required property SettingsStore settings

    width: parent ? parent.width : 0
    spacing: 14

    component Field: Rectangle {
        id: field

        property string value: ""
        property string placeholder: ""
        signal committed(string value)

        height: 32
        radius: 8
        color: Theme.alpha(Theme.onSurface, 0.035)
        border.width: 1
        border.color: input.activeFocus
                      ? Theme.alpha(Theme.primary, 0.4)
                      : Theme.alpha(Theme.onSurface, 0.08)

        TextInput {
            id: input
            anchors.fill: parent
            anchors.leftMargin: 9
            anchors.rightMargin: 9
            verticalAlignment: TextInput.AlignVCenter
            text: field.value
            color: Theme.onSurface
            selectionColor: Theme.secondary
            selectedTextColor: Theme.background
            font.family: Theme.fontFamily
            font.pixelSize: Theme.uiBody
            clip: true
            selectByMouse: true
            onEditingFinished: field.committed(text)
            onAccepted: field.committed(text)
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 9
            anchors.right: parent.right
            anchors.rightMargin: 9
            visible: input.text === "" && !input.activeFocus
            text: field.placeholder
            color: Theme.outlineVariant
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.uiBody
        }
    }

    component Chip: Rectangle {
        id: chip
        property string label: ""
        property bool selected: false
        signal clicked()

        implicitWidth: chipLabel.implicitWidth + 18
        height: 26
        radius: 6
        color: chip.selected
               ? Theme.alpha(Theme.primary, 0.16)
               : chipTouch.containsMouse ? Theme.alpha(Theme.onSurface, 0.07)
                                         : Theme.alpha(Theme.onSurface, 0.03)
        border.width: 1
        border.color: chip.selected
                      ? Theme.alpha(Theme.primary, 0.42)
                      : Theme.alpha(Theme.onSurface, 0.07)

        Text {
            id: chipLabel
            anchors.centerIn: parent
            text: chip.label
            color: chip.selected ? Theme.primary : Theme.onSurfaceVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.uiBody
            font.weight: Font.Medium
        }

        MouseArea {
            id: chipTouch
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    component Stepper: Row {
        id: stepper
        property int value: 5000
        property int step: 500
        property int minimum: 500
        property int maximum: 600000
        signal moved(int value)

        spacing: 2

        BarButton {
            anchors.verticalCenter: parent.verticalCenter
            label: "−"
            horizontalPadding: 5
            labelSize: Theme.fontXs
            onClicked: stepper.moved(Math.max(stepper.minimum,
                                              stepper.value - stepper.step))
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: 62
            horizontalAlignment: Text.AlignHCenter
            text: (stepper.value / 1000).toFixed(stepper.value % 1000 === 0 ? 0 : 1) + " s"
            color: Theme.onSurface
            font.family: Theme.fontFamily
            font.pixelSize: Theme.uiHint
        }

        BarButton {
            anchors.verticalCenter: parent.verticalCenter
            label: "+"
            horizontalPadding: 5
            labelSize: Theme.fontXs
            onClicked: stepper.moved(Math.min(stepper.maximum,
                                              stepper.value + stepper.step))
        }
    }

    Rectangle {
        id: section

        width: root.width
        implicitHeight: sectionColumn.implicitHeight
        radius: 12
        color: Theme.alpha(Theme.surfaceContainer, 0.62)
        border.width: 1
        border.color: Theme.alpha(Theme.onSurface, 0.055)

        Column {
            id: sectionColumn
            width: parent.width

            Item {
                width: parent.width
                height: 48

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: "CUSTOM MODULES"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.uiHeading
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.2
                }

                BarButton {
                    id: addButton
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    label: "+ Add module"
                    horizontalPadding: 10
                    labelSize: Theme.uiBody
                    active: true
                    onClicked: root.settings.addCustomModule()
                }
            }

            Column {
                id: sectionBody
                x: 14
                width: parent.width - 28
                spacing: 12

                Text {
                    width: parent.width
                    text: "Run any shell command and show its output in the bar. "
                          + "Poll mode re-runs on an interval; watch mode keeps the "
                          + "process alive and updates on each line. JSON output can "
                          + "be read with {{ field }} placeholders in the format. "
                          + "Click and scroll fields take a command, or action:<name> "
                          + "from `shell actions` to reuse a built-in power or media "
                          + "action."
                    color: Theme.outlineVariant
                    wrapMode: Text.Wrap
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.uiHint
                    lineHeight: 1.35
                }

                Column {
                    id: moduleList
                    width: parent.width
                    spacing: 10

                    Repeater {
                        model: root.settings.customModules

                        delegate: Rectangle {
                            id: moduleCard
                            required property var modelData

                            width: moduleList.width
                            implicitHeight: moduleColumn.implicitHeight + 24
                            radius: 10
                            color: Theme.alpha(Theme.surfaceContainer, 0.5)
                            border.width: 1
                            border.color: Theme.alpha(Theme.onSurface, 0.07)

                            Column {
                                id: moduleColumn
                                x: 12
                                y: 12
                                width: parent.width - 24
                                spacing: 8

                                Item {
                                    width: parent.width
                                    height: 32

                                    Field {
                                        anchors.left: parent.left
                                        anchors.right: deleteButton.left
                                        anchors.rightMargin: 10
                                        value: moduleCard.modelData.label
                                        placeholder: "Module label"
                                        onCommitted: function (value) {
                                            root.settings.updateCustomModule(
                                                moduleCard.modelData.id,
                                                { "label": value });
                                        }
                                    }

                                    BarButton {
                                        id: deleteButton
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        label: "Delete"
                                        horizontalPadding: 9
                                        labelSize: Theme.uiBody
                                        accessibleName: "Delete module "
                                                        + moduleCard.modelData.label
                                        onClicked: root.settings.removeCustomModule(
                                            moduleCard.modelData.id)
                                    }
                                }

                                Field {
                                    width: parent.width
                                    value: moduleCard.modelData.command
                                    placeholder: "command, run through sh -c"
                                    onCommitted: function (value) {
                                        root.settings.updateCustomModule(
                                            moduleCard.modelData.id,
                                            { "command": value });
                                    }
                                }

                                Field {
                                    width: parent.width
                                    value: moduleCard.modelData.format
                                    placeholder: "format: {{ output }} or {{ percentage }}%"
                                    onCommitted: function (value) {
                                        root.settings.updateCustomModule(
                                            moduleCard.modelData.id,
                                            { "format": value });
                                    }
                                }

                                Item {
                                    width: parent.width
                                    height: 32

                                    Text {
                                        id: iconLabel
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Icon"
                                        color: Theme.outlineVariant
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.uiHint
                                    }

                                    Field {
                                        anchors.left: iconLabel.right
                                        anchors.leftMargin: 8
                                        width: 170
                                        value: moduleCard.modelData.icon
                                        placeholder: "theme icon or glyph"
                                        onCommitted: function (value) {
                                            root.settings.updateCustomModule(
                                                moduleCard.modelData.id,
                                                { "icon": value });
                                        }
                                    }

                                    Row {
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 8

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: moduleCard.modelData.mode === "poll"
                                            text: "Every"
                                            color: Theme.outlineVariant
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.uiHint
                                        }

                                        Stepper {
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: moduleCard.modelData.mode === "poll"
                                            value: moduleCard.modelData.interval
                                            onMoved: root.settings.updateCustomModule(
                                                moduleCard.modelData.id,
                                                { "interval": value })
                                        }

                                        Chip {
                                            anchors.verticalCenter: parent.verticalCenter
                                            label: "Poll"
                                            selected: moduleCard.modelData.mode === "poll"
                                            onClicked: root.settings.updateCustomModule(
                                                moduleCard.modelData.id,
                                                { "mode": "poll" })
                                        }

                                        Chip {
                                            anchors.verticalCenter: parent.verticalCenter
                                            label: "Watch"
                                            selected: moduleCard.modelData.mode === "watch"
                                            onClicked: root.settings.updateCustomModule(
                                                moduleCard.modelData.id,
                                                { "mode": "watch" })
                                        }
                                    }
                                }

                                CustomModuleActionRow {
                                    width: parent.width
                                    leftLabel: "Left click"
                                    leftValue: moduleCard.modelData.leftClick
                                    rightLabel: "Right click"
                                    rightValue: moduleCard.modelData.rightClick
                                    onLeftCommitted: function (value) {
                                        root.settings.updateCustomModule(
                                            moduleCard.modelData.id,
                                            { "leftClick": value });
                                    }
                                    onRightCommitted: function (value) {
                                        root.settings.updateCustomModule(
                                            moduleCard.modelData.id,
                                            { "rightClick": value });
                                    }
                                }

                                CustomModuleActionRow {
                                    width: parent.width
                                    leftLabel: "Scroll up"
                                    leftValue: moduleCard.modelData.scrollUp
                                    rightLabel: "Scroll down"
                                    rightValue: moduleCard.modelData.scrollDown
                                    onLeftCommitted: function (value) {
                                        root.settings.updateCustomModule(
                                            moduleCard.modelData.id,
                                            { "scrollUp": value });
                                    }
                                    onRightCommitted: function (value) {
                                        root.settings.updateCustomModule(
                                            moduleCard.modelData.id,
                                            { "scrollDown": value });
                                    }
                                }

                                Item {
                                    width: parent.width
                                    height: 32

                                    Text {
                                        anchors.left: parent.left
                                        anchors.right: hideToggle.left
                                        anchors.rightMargin: 12
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Hide when output is empty, 0 or false"
                                        color: Theme.outlineVariant
                                        elide: Text.ElideRight
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.uiHint
                                    }

                                    Toggle {
                                        id: hideToggle
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        checked: moduleCard.modelData.hideIfEmpty
                                        accessibleName: "Hide module when output is empty"
                                        onToggled: function (checked) {
                                            root.settings.updateCustomModule(
                                                moduleCard.modelData.id,
                                                { "hideIfEmpty": checked });
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Item { width: 1; height: 14 }
            }
        }
    }
}
