import QtQuick
import Quickshell
import Quickshell.Services.Notifications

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
    readonly property var actions: notification && notification.actions
                                  ? notification.actions.slice(0, 3) : []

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
        return Quickshell.iconPath(iconName, "");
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
        return entry && entry.icon ? Quickshell.iconPath(entry.icon, true) : "";
    }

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

        onClicked: root.expanded = !root.expanded
        onDoubleClicked: {
            if (root.notification)
                root.invoke(root.notification.id, "default");
        }
    }

    Rectangle {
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
            anchors.centerIn: parent
            width: 16
            height: 16
            sourceSize.width: 16
            sourceSize.height: 16
            source: root.appIconUrl
        }

        Text {
            anchors.centerIn: parent
            visible: appIconImage.status !== Image.Ready
            text: "\uf0f3"
            color: root.critical ? Theme.error : Theme.secondary
            font.family: Theme.fontFamily
            font.pixelSize: 11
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
