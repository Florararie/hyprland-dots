import QtQuick

// Editor for user-defined shell-command modules. Definitions live in
// settings.customModules and are added to the bar from a zone's + Add menu.
Item {
    id: root

    required property SettingsStore settings

    implicitHeight: column.implicitHeight

    component Field: Rectangle {
        id: field

        property string value: ""
        property string placeholder: ""
        signal committed(string value)

        height: 28
        radius: 6
        color: Theme.alpha(Theme.onSurface, 0.035)
        border.width: 1
        border.color: input.activeFocus
                      ? Theme.alpha(Theme.primary, 0.4)
                      : Theme.alpha(Theme.onSurface, 0.08)

        TextInput {
            id: input
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            verticalAlignment: TextInput.AlignVCenter
            text: field.value
            color: Theme.onSurface
            selectionColor: Theme.secondary
            selectedTextColor: Theme.background
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            clip: true
            selectByMouse: true
            onEditingFinished: field.committed(text)
            onAccepted: field.committed(text)
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.right: parent.right
            visible: input.text === "" && !input.activeFocus
            text: field.placeholder
            color: Theme.outlineVariant
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }

    component Chip: Rectangle {
        id: chip
        property string label: ""
        property bool selected: false
        signal clicked()

        implicitWidth: chipLabel.implicitWidth + 16
        height: 22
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
            font.pixelSize: Theme.fontXs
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
            font.pixelSize: Theme.fontXs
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

    Column {
        id: column
        width: parent.width
        spacing: 8

        Item {
            width: parent.width
            height: 26

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "CUSTOM MODULES"
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }

            BarButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                label: "+ Add module"
                horizontalPadding: 9
                labelSize: Theme.fontXs
                active: true
                onClicked: root.settings.addCustomModule()
            }
        }

        Text {
            width: parent.width
            text: "Run any shell command and show its output in the bar. Poll mode " +
                  "re-runs on an interval; watch mode keeps the process alive and " +
                  "updates on each line. JSON output can be read with {{ field }} " +
                  "placeholders in the format."
            color: Theme.outlineVariant
            wrapMode: Text.Wrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            lineHeight: 1.2
        }

        Repeater {
            model: root.settings.customModules

            delegate: Rectangle {
                id: moduleCard
                required property var modelData

                width: column.width
                height: moduleColumn.implicitHeight + 20
                radius: 10
                color: Theme.alpha(Theme.onSurface, 0.022)
                border.width: 1
                border.color: Theme.alpha(Theme.onSurface, 0.07)

                Column {
                    id: moduleColumn
                    x: 10
                    y: 10
                    width: parent.width - 20
                    spacing: 7

                    Item {
                        width: parent.width
                        height: 28

                        Field {
                            anchors.left: parent.left
                            anchors.right: removeLabel.left
                            anchors.rightMargin: 10
                            value: moduleCard.modelData.label
                            placeholder: "Module label"
                            onCommitted: function (value) {
                                root.settings.updateCustomModule(moduleCard.modelData.id,
                                                                 { "label": value });
                            }
                        }

                        Text {
                            id: removeLabel
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Delete"
                            color: removeTouch.containsMouse ? Theme.primary : Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs

                            MouseArea {
                                id: removeTouch
                                anchors.fill: parent
                                anchors.margins: -6
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.settings.removeCustomModule(
                                    moduleCard.modelData.id)
                            }
                        }
                    }

                    Field {
                        width: parent.width
                        height: 44
                        value: moduleCard.modelData.command
                        placeholder: "command, run through sh -c"
                        onCommitted: function (value) {
                            root.settings.updateCustomModule(moduleCard.modelData.id,
                                                             { "command": value });
                        }
                    }

                    Field {
                        width: parent.width
                        value: moduleCard.modelData.format
                        placeholder: "format: {{ output }} or {{ percentage }}%"
                        onCommitted: function (value) {
                            root.settings.updateCustomModule(moduleCard.modelData.id,
                                                             { "format": value });
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: 14

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Icon"
                            color: Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                        }

                        Field {
                            width: 150
                            value: moduleCard.modelData.icon
                            placeholder: "theme icon or glyph"
                            onCommitted: function (value) {
                                root.settings.updateCustomModule(moduleCard.modelData.id,
                                                                 { "icon": value });
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Every"
                            color: Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                        }

                        Stepper {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: moduleCard.modelData.mode === "poll"
                            value: moduleCard.modelData.interval
                            onMoved: root.settings.updateCustomModule(
                                moduleCard.modelData.id, { "interval": value })
                        }

                        Chip {
                            anchors.verticalCenter: parent.verticalCenter
                            label: "Poll"
                            selected: moduleCard.modelData.mode === "poll"
                            onClicked: root.settings.updateCustomModule(
                                moduleCard.modelData.id, { "mode": "poll" })
                        }

                        Chip {
                            anchors.verticalCenter: parent.verticalCenter
                            label: "Watch"
                            selected: moduleCard.modelData.mode === "watch"
                            onClicked: root.settings.updateCustomModule(
                                moduleCard.modelData.id, { "mode": "watch" })
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: 8

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 74
                            text: "Left click"
                            color: Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                        }

                        Field {
                            width: (parent.width - 74 - 24) / 2
                            value: moduleCard.modelData.leftClick
                            placeholder: "command"
                            onCommitted: function (value) {
                                root.settings.updateCustomModule(moduleCard.modelData.id,
                                                                 { "leftClick": value });
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 66
                            text: "Right click"
                            color: Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                        }

                        Field {
                            width: (parent.width - 74 - 66 - 24) / 2
                            value: moduleCard.modelData.rightClick
                            placeholder: "command"
                            onCommitted: function (value) {
                                root.settings.updateCustomModule(moduleCard.modelData.id,
                                                                 { "rightClick": value });
                            }
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: 8

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 74
                            text: "Scroll up"
                            color: Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                        }

                        Field {
                            width: (parent.width - 74 - 24) / 2
                            value: moduleCard.modelData.scrollUp
                            placeholder: "command"
                            onCommitted: function (value) {
                                root.settings.updateCustomModule(moduleCard.modelData.id,
                                                                 { "scrollUp": value });
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 66
                            text: "Scroll down"
                            color: Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                        }

                        Field {
                            width: (parent.width - 74 - 66 - 24) / 2
                            value: moduleCard.modelData.scrollDown
                            placeholder: "command"
                            onCommitted: function (value) {
                                root.settings.updateCustomModule(moduleCard.modelData.id,
                                                                 { "scrollDown": value });
                            }
                        }
                    }

                    Row {
                        width: parent.width
                        spacing: 8

                        Text {
                            width: 74 + 150
                            text: "Hide when output is empty, 0 or false"
                            color: Theme.outlineVariant
                            wrapMode: Text.Wrap
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                        }

                        Toggle {
                            anchors.verticalCenter: parent.verticalCenter
                            checked: moduleCard.modelData.hideIfEmpty
                            onToggled: function (checked) {
                                root.settings.updateCustomModule(
                                    moduleCard.modelData.id, { "hideIfEmpty": checked });
                            }
                        }
                    }
                }
            }
        }
    }
}
