import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Item {
    id: root

    required property ShellState state
    property SettingsStore settings
    property var items: []
    property var dismiss: function (id) {}
    property var clearAll: function () {}
    property var invoke: function (id, actionId) {}

    implicitWidth: 384
    implicitHeight: content.implicitHeight + Theme.panelPadding * 2

    property var expandedGroups: ({})
    property int expansionVersion: 0

    readonly property int trackedCount: items.length


    // Every app gets a group header, even for a single notification, like
    // Wayle. Grouping by app name keeps server/DM notifications together
    // regardless of which icon each message carries.
    readonly property var rows: {
        var version = expansionVersion;
        var groups = [];
        var byKey = {};
        for (var i = 0; i < items.length; i++) {
            var item = items[i];
            var key = (item.appName !== ""
                       ? item.appName
                       : (item.desktopEntry || item.appIcon || "Notification")).toLowerCase();
            if (!byKey[key]) {
                byKey[key] = {
                    "key": key,
                    "appName": item.appName !== "" ? item.appName : "Notification",
                    "appIcon": item.appIcon,
                    "desktopEntry": item.desktopEntry,
                    "image": item.image.indexOf("image://icon/") === 0 ? item.image : "",
                    "latest": item,
                    "items": []
                };
                groups.push(byKey[key]);
            }
            if (byKey[key].appIcon === "" && item.appIcon !== "")
                byKey[key].appIcon = item.appIcon;
            if (byKey[key].desktopEntry === "" && item.desktopEntry)
                byKey[key].desktopEntry = item.desktopEntry;
            if (byKey[key].image === "" && item.image.indexOf("image://icon/") === 0)
                byKey[key].image = item.image;
            byKey[key].items.push(item);
        }

        var out = [];
        for (var g = 0; g < groups.length; g++)
            out.push({ "group": groups[g] });
        return out;
    }

    function clearGroupFor(group) {
        if (!group)
            return;
        for (var i = 0; i < group.items.length; i++)
            root.dismiss(group.items[i].id);
    }

    function toggleGroup(key) {
        var next = {};
        for (var k in expandedGroups) {
            if (k !== key && expandedGroups[k])
                next[k] = true;
        }
        if (!expandedGroups[key])
            next[key] = true;
        expandedGroups = next;
        expansionVersion += 1;
    }

    PanelBackground {
        anchors.fill: parent
    }

    Column {
        id: content
        anchors.top: parent.top
        anchors.topMargin: Theme.panelPadding
        anchors.left: parent.left
        anchors.leftMargin: Theme.panelPadding
        width: parent.width - Theme.panelPadding * 2
        spacing: 11

        Item {
            width: parent.width
            height: 18

            PanelHeader {
                width: parent.width - clearButton.width - 12
                title: "Notifications"
            }

            Text {
                id: clearButton
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                visible: root.items.length > 0
                text: "Clear all"
                color: clearTouch.containsMouse ? Theme.primary : Theme.secondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs

                MouseArea {
                    id: clearTouch
                    anchors.fill: parent
                    anchors.margins: -5
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.clearAll()
                }
            }
        }

        Item {
            width: parent.width
            height: 30

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Do not disturb"
                color: root.state.dnd ? Theme.warning : Theme.onSurface
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                font.weight: Font.Medium
            }

            Toggle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: root.state.dnd
                accent: Theme.warning
                onToggled: function (checked) {
                    root.state.dnd = checked;
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.08)
        }

        Item {
            width: parent.width
            height: 18

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "INBOX"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.items.length > 0 ? root.items.length + " tracked" : ""
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }
        }

        Flickable {
            id: inbox
            width: parent.width
            height: root.items.length > 0
                    ? Math.min(inboxColumn.implicitHeight, 600) : 0
            contentWidth: width
            contentHeight: inboxColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            visible: root.items.length > 0

            Column {
                id: inboxColumn
                width: inbox.width
                spacing: 8

                Repeater {
                    model: root.rows

                    delegate: Item {
                        id: rowSlot
                        required property var modelData

                        width: inboxColumn.width
                        height: modelData.group !== undefined
                                ? groupCard.implicitHeight
                                : singleCard.implicitHeight

                        NotificationGroup {
                            id: groupCard
                            width: rowSlot.width
                            visible: modelData.group !== undefined
                            group: modelData.group
                            expanded: modelData.group !== undefined
                                      && root.expandedGroups[modelData.group.key] === true
                            toggle: function () {
                                if (modelData.group !== undefined)
                                    root.toggleGroup(modelData.group.key);
                            }
                            dismiss: root.dismiss
                            clearGroup: root.clearGroupFor
                            invoke: root.invoke
                        }

                        NotificationCard {
                            id: singleCard
                            visible: modelData.group === undefined
                            width: rowSlot.width
                            notification: modelData.item !== undefined ? modelData.item : null
                            dismiss: root.dismiss
                            invoke: root.invoke
                        }
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: 132
            visible: root.items.length === 0

            Column {
                anchors.centerIn: parent
                spacing: 8

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "\uf0f3"
                    color: Theme.alpha(Theme.onSurface, 0.16)
                    font.family: Theme.fontFamily
                    font.pixelSize: 30
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "All caught up"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                }
            }
        }
    }
}
