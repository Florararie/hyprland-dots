import QtQuick
import "../core"
import "../bar"
import "../components"

// Notifications page: structured per-app rules.
//
// The catalog's "Per-app rules" text field stays above this card as the
// advanced fallback. Rules added here are matched first, so the common case
// (pick an app, choose popup mode, urgency, sound or a snooze) needs no text
// syntax at all.
Rectangle {
    id: root

    property var settings: null
    property var panel: null
    property var service: null

    readonly property var rules: settings && Array.isArray(settings.notificationAppRules)
                                 ? settings.notificationAppRules : []
    readonly property bool hasSnoozed: {
        for (var i = 0; i < rules.length; i++) {
            if (rules[i].snoozeUntil > now)
                return true;
        }
        return false;
    }

    // Recent senders give the picker its app list without a dependency on
    // desktop-entry scanning. Exact matches already covered by a rule are
    // hidden, and the order follows the inbox (newest first).
    readonly property var recentApps: {
        var out = [];
        var seen = {};
        var list = service && service.notifications ? service.notifications : [];
        for (var i = 0; i < list.length && out.length < 6; i++) {
            var name = list[i].appName ? String(list[i].appName).trim() : "";
            if (name === "" || seen[name.toLowerCase()] === true)
                continue;
            seen[name.toLowerCase()] = true;
            var covered = false;
            for (var j = 0; j < rules.length; j++) {
                if (String(rules[j].pattern).toLowerCase() === name.toLowerCase())
                    covered = true;
            }
            if (!covered)
                out.push(name);
        }
        return out;
    }

    property double now: Date.now()

    Timer {
        interval: 30000
        repeat: true
        running: root.hasSnoozed
        onTriggered: root.now = Date.now()
    }

    function addRule(text) {
        var value = typeof text === "string" ? text.trim() : "";
        if (value === "" || !root.settings)
            return;
        root.settings.addNotificationAppRule(value);
        addField.clear();
    }

    width: parent ? parent.width : 0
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
            height: 40

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 7
                text: "APP RULES"
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.uiHeading
                font.weight: Font.DemiBold
                font.letterSpacing: 1.2
            }

            Text {
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 7
                visible: root.rules.length > 0
                text: root.rules.length + (root.rules.length === 1 ? " app" : " apps")
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.uiHint
            }
        }

        Column {
            x: 14
            width: parent.width - 28
            spacing: 12

            Text {
                width: parent.width
                text: "Override popups, urgency, sounds and snoozing for one app. "
                      + "Rules match the sender name and desktop entry; * matches "
                      + "anything. The text rules above still apply when no card "
                      + "here matches."
                color: Theme.outlineVariant
                wrapMode: Text.Wrap
                font.family: Theme.fontFamily
                font.pixelSize: Theme.uiHint
                lineHeight: 1.35
            }

            Text {
                width: parent.width
                visible: root.rules.length === 0
                text: "No app rules yet. Add one below, or pick a recent sender."
                color: Theme.outlineVariant
                wrapMode: Text.Wrap
                font.family: Theme.fontFamily
                font.pixelSize: Theme.uiHint
            }

            Column {
                width: parent.width
                spacing: 10

                Repeater {
                    model: root.rules

                    delegate: NotificationRuleCard {
                        required property var modelData

                        width: parent.width
                        rule: modelData
                        settings: root.settings
                        panel: root.panel
                        now: root.now
                    }
                }
            }

            Item {
                width: parent.width
                height: 32

                SettingsCommandField {
                    id: addField
                    anchors.left: parent.left
                    anchors.right: addButton.left
                    anchors.rightMargin: 10
                    placeholder: "App name or pattern, e.g. discord"
                    onCommitted: function (value) { root.addRule(value); }
                }

                BarButton {
                    id: addButton
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    label: "+ Add rule"
                    horizontalPadding: 10
                    labelSize: Theme.uiBody
                    active: true
                    accessibleName: "Add notification rule"
                    onClicked: root.addRule(addField.text)
                }
            }

            Flow {
                width: parent.width
                spacing: 6
                visible: root.recentApps.length > 0

                Text {
                    height: 28
                    verticalAlignment: Text.AlignVCenter
                    text: "RECENT"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.uiHint
                }

                Repeater {
                    model: root.recentApps

                    delegate: NotificationAppChip {
                        required property var modelData

                        label: modelData
                        onClicked: root.addRule(modelData)
                    }
                }
            }

            Item { width: 1; height: 2 }
        }

        Item { width: 1; height: 14 }
    }
}
