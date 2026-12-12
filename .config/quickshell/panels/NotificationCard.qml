import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../core"

Item {
    id: root

    property var notification: null
    property var dismiss: function (id) {}
    property var invoke: function (id, actionId) {}
    property bool expanded: false

    readonly property bool critical: notification !== null
                                     && notification.urgency === NotificationUrgency.Critical

    // When a client sends a default action (Discord/Vencord updates do), a
    // single click should run it instead of only toggling the body.
    readonly property bool hasDefaultAction: {
        for (var i = 0; i < actions.length; i++) {
            if (actions[i].id === "default")
                return true;
        }
        return false;
    }
    // Skip actions with no label (Discord sends a single empty-labelled
    // "default" action) so they do not render as invisible chips. A default
    // action is still worth surfacing, since it is the notification's click
    // behaviour.
    readonly property var actions: {
        if (!notification || !notification.actions)
            return [];
        var out = [];
        for (var i = 0; i < notification.actions.length; i++) {
            var action = notification.actions[i];
            var id = action.id !== undefined ? action.id : action.identifier;
            var raw = action.label !== undefined ? action.label : action.text;
            var label = raw ? raw.trim() : "";
            if (label === "" && id !== "default")
                continue;
            out.push({ "id": id, "label": label === "" ? "Open" : label });
        }
        return out.slice(0, 3);
    }

    function timeAgo(stamp) {
        if (!stamp)
            return "";
        var seconds = Math.max(0, Math.round((Date.now() - stamp) / 1000));
        if (seconds < 60)
            return "now";
        var minutes = Math.floor(seconds / 60);
        if (minutes < 60)
            return minutes + "m";
        var hours = Math.floor(minutes / 60);
        if (hours < 24)
            return hours + "h";
        return Math.floor(hours / 24) + "d";
    }

    function appIconSource(iconName) {
        if (!iconName)
            return "";
        if (iconName.charAt(0) === "/")
            return "file://" + iconName;
        if (iconName.indexOf("image://") === 0)
            return iconName;
        return Quickshell.hasThemeIcon(iconName)
               ? Quickshell.iconPath(iconName, true) : "";
    }

    readonly property string appIconUrl: {
        if (!notification)
            return "";
        var icon = notification.appIcon;
        if (icon === "" && notification.image.indexOf("image://icon/") === 0)
            icon = notification.image.substring("image://icon/".length);
        var resolved = root.appIconSource(icon);
        if (resolved !== "")
            return resolved;
        var entry = notification.desktopEntry
                    ? DesktopEntries.heuristicLookup(notification.desktopEntry) : null;
        return entry && entry.icon && Quickshell.hasThemeIcon(entry.icon)
               ? Quickshell.iconPath(entry.icon, true) : "";
    }

    // Quickshell reports notification file images as image://icon/<path>.
    // Icons such as image://icon/discord are not bitmaps; skip those.
    readonly property string imageUrl: {
        if (!notification || notification.image === "")
            return "";
        var value = notification.image;
        if (value.indexOf("image://icon/") === 0) {
            var path = value.substring("image://icon/".length);
            if (path.charAt(0) === "/")
                return "file://" + path;
            if (path.indexOf("http://") === 0 || path.indexOf("https://") === 0)
                return path;
        }
        return value;
    }

    readonly property bool hasImage: imageUrl !== ""
                                     && imageUrl.indexOf("image://icon/") !== 0

    implicitHeight: notifColumn.implicitHeight + 20

    Rectangle {
        anchors.fill: parent
        radius: 11
        color: rowTouch.containsMouse
               ? Theme.alpha(Theme.onSurface, 0.06)
               : Theme.alpha(Theme.onSurface, 0.035)
        border.width: 1
        border.color: root.critical
                      ? Theme.alpha(Theme.error, 0.30)
                      : Theme.alpha(Theme.onSurface, 0.06)
    }

    MouseArea {
        id: rowTouch
        anchors.fill: root
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.hasDefaultAction && root.notification)
                root.invoke(root.notification.id, "default");
            else
                root.expanded = !root.expanded;
        }
        onDoubleClicked: root.expanded = !root.expanded
    }

    Rectangle {
        id: appIcon
        anchors.left: root.left
        anchors.leftMargin: 10
        anchors.top: root.top
        anchors.topMargin: 10
        width: 28
        height: 28
        radius: 7
        color: Theme.alpha(Theme.secondary, 0.16)

        Image {
            id: appIconImage
            anchors.centerIn: parent
            width: 17
            height: 17
            sourceSize.width: 17
            sourceSize.height: 17
            source: root.appIconUrl
        }

        Text {
            anchors.centerIn: parent
            visible: appIconImage.status !== Image.Ready
            text: "\uf0f3"
            color: Theme.secondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(12)
        }
    }

    ClippingRectangle {
        id: thumbnail
        visible: root.hasImage
        anchors.right: root.right
        anchors.rightMargin: 10
        anchors.top: root.top
        anchors.topMargin: 28
        width: 40
        height: 40
        radius: 8
        color: Theme.alpha(Theme.onSurface, 0.05)

        Image {
            anchors.fill: parent
            source: root.imageUrl
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
        }
    }

    Column {
        id: notifColumn
        anchors.left: appIcon.right
        anchors.leftMargin: 10
        anchors.right: root.hasImage ? thumbnail.left : root.right
        anchors.rightMargin: 10
        anchors.top: root.top
        anchors.topMargin: 10
        spacing: 3

        Item {
            width: parent.width
            height: 16

            Text {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.rightMargin: 18
                text: root.notification && root.notification.appName !== ""
                      ? root.notification.appName
                      : "Notification"
                color: Theme.primary
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.DemiBold
            }
        }

        Text {
            width: parent.width
            text: root.notification ? root.notification.summary : ""
            color: Theme.onSurface
            elide: Text.ElideRight
            wrapMode: root.expanded ? Text.Wrap : Text.NoWrap
            maximumLineCount: root.expanded ? 4 : 1
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.weight: Font.Medium
        }

        Text {
            width: parent.width
            visible: root.notification && root.notification.body !== ""
            text: root.notification ? root.notification.body : ""
            color: Theme.onSurfaceVariant
            wrapMode: Text.Wrap
            maximumLineCount: root.expanded ? 32 : 2
            elide: root.expanded ? Text.ElideNone : Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
            lineHeight: 1.18
        }

        Item {
            width: parent.width
            height: Math.max(actionRow.height, stampText.height)

            Flow {
                id: actionRow
                width: parent.width - stampText.implicitWidth - 8
                spacing: 5
                visible: root.actions.length > 0

                Repeater {
                    model: root.actions

                    delegate: Rectangle {
                        id: actionChip
                        required property var modelData

                        width: actionLabel.implicitWidth + 16
                        height: 22
                        radius: 6
                        color: actionTouch.containsMouse
                               ? Theme.alpha(Theme.primary, 0.2)
                               : Theme.alpha(Theme.primary, 0.1)

                        Text {
                            id: actionLabel
                            anchors.centerIn: parent
                            text: actionChip.modelData.label
                            color: Theme.primary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                            font.weight: Font.Medium
                        }

                        MouseArea {
                            id: actionTouch
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.invoke(root.notification.id,
                                                   actionChip.modelData.id)
                        }
                    }
                }
            }

            Text {
                id: stampText
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                text: root.notification ? root.timeAgo(root.notification.time) : ""
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }
        }
    }

    // Close stays at the top-right of the card.
    Text {
        id: closeButton
        anchors.right: root.right
        anchors.top: root.top
        anchors.rightMargin: 9
        anchors.topMargin: 7
        text: "\uf00d"
        color: closeTouch.containsMouse ? Theme.primary : Theme.outlineVariant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs

        MouseArea {
            id: closeTouch
            anchors.fill: parent
            anchors.margins: -6
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.dismiss(root.notification.id)
        }
    }
}
