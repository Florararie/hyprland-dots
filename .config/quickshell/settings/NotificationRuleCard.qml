import QtQuick
import "../core"
import "../bar"

// One app rule in the notifications page editor. Popup mode, urgency, sound
// and snooze are stored on the rule; the text rules higher in the catalog
// still cover apps that have no card here.
Rectangle {
    id: root

    property var rule: null
    property var settings: null
    property var panel: null
    property double now: Date.now()

    readonly property bool snoozed: rule !== null
                                    && typeof rule.snoozeUntil === "number"
                                    && rule.snoozeUntil > now
    readonly property int snoozeLeft: snoozed
                                      ? Math.max(1, Math.ceil((rule.snoozeUntil - now) / 60000))
                                      : 0

    function patch(values) {
        root.settings.updateNotificationAppRule(root.rule.id, values);
    }

    width: parent ? parent.width : 0
    implicitHeight: column.implicitHeight + 24
    radius: 10
    color: Theme.alpha(Theme.surfaceContainer, 0.5)
    border.width: 1
    border.color: Theme.alpha(Theme.onSurface, 0.07)

    Column {
        id: column
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 8

        Item {
            width: parent.width
            height: 32

            SettingsCommandField {
                anchors.left: parent.left
                anchors.right: deleteButton.left
                anchors.rightMargin: 10
                value: root.rule ? root.rule.pattern : ""
                placeholder: "App name or pattern; * matches anything"
                onCommitted: function (value) {
                    if (value.trim() !== "" && value !== root.rule.pattern)
                        root.patch({ "pattern": value.trim() });
                }
            }

            BarButton {
                id: deleteButton
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                label: "Delete"
                horizontalPadding: 9
                labelSize: Theme.uiBody
                accessibleName: "Delete rule for " + (root.rule ? root.rule.pattern : "")
                onClicked: root.settings.removeNotificationAppRule(root.rule.id)
            }
        }

        Item {
            width: parent.width
            height: 32

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Mode"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.uiHint
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                SettingsChoiceButton {
                    label: "Show"
                    selected: root.rule.mode === "allow"
                    onClicked: root.patch({ "mode": "allow" })
                }

                SettingsChoiceButton {
                    label: "Inbox only"
                    selected: root.rule.mode === "quiet"
                    onClicked: root.patch({ "mode": "quiet" })
                }

                SettingsChoiceButton {
                    label: "Block"
                    selected: root.rule.mode === "block"
                    onClicked: root.patch({ "mode": "block" })
                }
            }
        }

        Item {
            width: parent.width
            height: 32

            Text {
                id: urgencyLabel
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Urgency"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.uiHint
            }

            SettingsSelect {
                id: urgencySelect
                anchors.left: urgencyLabel.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                panel: root.panel
                width: 140
                options: [
                    { "value": "", "label": "Inherit" },
                    { "value": "low", "label": "Low" },
                    { "value": "normal", "label": "Normal" },
                    { "value": "critical", "label": "Critical" }
                ]
                value: root.rule.urgency
                onSelected: function (value) {
                    root.patch({ "urgency": value });
                }
            }

            Text {
                id: soundLabel
                anchors.left: urgencySelect.right
                anchors.leftMargin: 24
                anchors.verticalCenter: parent.verticalCenter
                text: "Sound"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.uiHint
            }

            SettingsSelect {
                anchors.left: soundLabel.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                panel: root.panel
                width: 130
                options: [
                    { "value": "", "label": "Off" },
                    { "value": "on", "label": "On" }
                ]
                value: root.rule.sound
                onSelected: function (value) {
                    root.patch({ "sound": value });
                }
            }
        }

        Item {
            width: parent.width
            height: 32

            Text {
                anchors.left: parent.left
                anchors.right: snoozeButtons.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: root.snoozed
                      ? "Snoozed · " + root.snoozeLeft + " min left"
                      : "Popups and sounds follow this rule"
                color: root.snoozed ? Theme.warning : Theme.outlineVariant
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.uiHint
            }

            Row {
                id: snoozeButtons
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                BarButton {
                    label: "1h"
                    horizontalPadding: 9
                    labelSize: Theme.uiBody
                    accessibleName: "Snooze " + root.rule.pattern + " for one hour"
                    onClicked: root.settings.snoozeNotificationAppRule(root.rule.id, 60)
                }

                BarButton {
                    label: "4h"
                    horizontalPadding: 9
                    labelSize: Theme.uiBody
                    accessibleName: "Snooze " + root.rule.pattern + " for four hours"
                    onClicked: root.settings.snoozeNotificationAppRule(root.rule.id, 240)
                }

                BarButton {
                    visible: root.snoozed
                    label: "Resume"
                    horizontalPadding: 9
                    labelSize: Theme.uiBody
                    accessibleName: "Resume notifications for " + root.rule.pattern
                    onClicked: root.settings.resumeNotificationAppRule(root.rule.id)
                }
            }
        }
    }
}
