import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../core"

// A notification row inside a grouped card. Unlike NotificationCard this does
// not draw its own background: the group owns the surface and these rows are
// separated by hairlines, which keeps an expanded stack reading as one item.
Item {
    id: root

    property var notification: null
    property bool showSeparator: false
    property var dismiss: function (id) {}
    property var invoke: function (id, actionId) {}

    // Clicking a row reveals the whole body. Reset whenever the delegate is
    // recycled for a different notification.
    property bool expanded: false
    onNotificationChanged: expanded = false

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

    implicitHeight: content.implicitHeight + 18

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

    Rectangle {
        anchors.fill: parent
        color: rowTouch.containsMouse ? Theme.alpha(Theme.onSurface, 0.035) : "transparent"

        Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }

    Rectangle {
        visible: root.showSeparator
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        height: 1
        color: Theme.alpha(Theme.onSurface, 0.07)
    }

    MouseArea {
        id: rowTouch
        anchors.fill: parent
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

    // Sender avatars replace the app icon here, so a Discord message shows the
    // person who sent it rather than the Discord logo a second time.
    ClippingRectangle {
        id: appIcon
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.top: parent.top
        anchors.topMargin: 9
        width: 26
        height: 26
        radius: 7
        color: root.critical
               ? Theme.alpha(Theme.error, 0.16)
               : Theme.alpha(Theme.secondary, 0.14)

        Image {
            id: appIconImage
            anchors.fill: parent
            sourceSize.width: 26
            sourceSize.height: 26
            fillMode: Image.PreserveAspectCrop
            source: root.hasImage ? root.imageUrl : root.appIconUrl
        }

        Text {
            anchors.centerIn: parent
            visible: appIconImage.status !== Image.Ready
            text: "\uf0f3"
            color: root.critical ? Theme.error : Theme.secondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(11)
        }
    }

    Column {
        id: content
        anchors.left: appIcon.right
        anchors.leftMargin: 10
        anchors.right: root.right
        anchors.rightMargin: 24
        anchors.top: parent.top
        anchors.topMargin: 9
        spacing: 2

        Item {
            width: parent.width
            height: 16

            Text {
                anchors.left: parent.left
                anchors.right: timeText.left
                anchors.rightMargin: 8
                text: root.notification ? root.notification.summary : ""
                color: Theme.onSurface
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                font.weight: Font.Medium
            }

            Text {
                id: timeText
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.notification ? root.timeAgo(root.notification.time) : ""
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }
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
            lineHeight: 1.15
        }

        Flow {
            width: parent.width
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
    }

    Text {
        id: closeButton
        anchors.right: root.right
        anchors.top: root.top
        anchors.rightMargin: 10
        anchors.topMargin: 8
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
