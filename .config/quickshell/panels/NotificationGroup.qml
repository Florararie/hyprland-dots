import QtQuick
import Quickshell
import Quickshell.Widgets
import "../core"

// One app's notification stack. The group always renders as a single rounded
// card: the header stays, collapsed previews sit inside it, and expanding
// replaces the previews with hairline-separated rows instead of separate cards.
Item {
    id: root

    property var group: null
    property bool expanded: false
    property var toggle: function () {}
    property var dismiss: function (id) {}
    property var clearGroup: function (group) {}
    property var invoke: function (id, actionId) {}

    readonly property int count: group ? group.items.length : 0
    readonly property bool headerHovered: headerTouch.containsMouse

    implicitHeight: content.implicitHeight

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

    // Quickshell reports notification file images as image://icon/<path>.
    // Icons such as image://icon/discord are not bitmaps; skip those.
    function imageFor(data) {
        if (!data || !data.image)
            return "";
        var value = data.image;
        if (value.indexOf("image://icon/") === 0) {
            var path = value.substring("image://icon/".length);
            if (path.charAt(0) === "/")
                return "file://" + path;
            if (path.indexOf("http://") === 0 || path.indexOf("https://") === 0)
                return path;
            return "";
        }
        return value;
    }

    function iconFromData(data) {
        if (!data)
            return "";
        var icon = data.appIcon;
        if (icon === "" && data.image.indexOf("image://icon/") === 0)
            icon = data.image.substring("image://icon/".length);
        var resolved = root.appIconSource(icon);
        if (resolved !== "")
            return resolved;
        var entry = data.desktopEntry
                    ? DesktopEntries.heuristicLookup(data.desktopEntry) : null;
        return entry && entry.icon && Quickshell.hasThemeIcon(entry.icon)
               ? Quickshell.iconPath(entry.icon, true) : "";
    }

    readonly property string groupIconSource: {
        var data = root.group ? root.group.latest : null;
        if (!data && root.group && root.group.items.length > 0)
            data = root.group.items[0];
        return root.iconFromData(data);
    }

    // A message row opens the default action when the client supplied one;
    // otherwise it just reveals the group so the body can be read.
    function defaultActionFor(data) {
        if (!data || !data.actions)
            return false;
        for (var i = 0; i < data.actions.length; i++) {
            if (data.actions[i].id === "default")
                return true;
        }
        return false;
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

    Rectangle {
        id: frame
        width: parent.width
        height: content.implicitHeight
        radius: 11
        color: Theme.alpha(Theme.onSurface, 0.035)
        border.width: 1
        border.color: root.expanded
                      ? Theme.alpha(Theme.primary, 0.18)
                      : Theme.alpha(Theme.onSurface, 0.06)

        Behavior on border.color { ColorAnimation { duration: Theme.animFast } }

        Column {
            id: content
            width: parent.width

            // Header ----------------------------------------------------
            Item {
                width: parent.width
                height: 50

                Rectangle {
                    anchors.fill: parent
                    radius: 11
                    color: root.headerHovered ? Theme.alpha(Theme.onSurface, 0.035)
                                              : "transparent"

                    Behavior on color { ColorAnimation { duration: Theme.animFast } }
                }

                Rectangle {
                    id: appIcon
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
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
                        source: root.groupIconSource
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

                Text {
                    id: nameText
                    anchors.left: appIcon.right
                    anchors.leftMargin: 10
                    anchors.right: clearLabel.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: (root.group ? root.group.appName : "")
                          + (root.count > 0 ? " (" + root.count + ")" : "")
                    color: Theme.onSurface
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.weight: Font.Medium
                }

                Text {
                    id: clearLabel
                    // Keep the label above the header-wide MouseArea declared
                    // below; otherwise "Clear" only toggles the group.
                    z: 2
                    anchors.right: chevron.left
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Clear"
                    color: clearTouch.containsMouse ? Theme.primary : Theme.outlineVariant
                    opacity: root.headerHovered ? 1 : 0
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.weight: Font.Medium

                    Behavior on opacity { NumberAnimation { duration: Theme.animFast } }

                    MouseArea {
                        id: clearTouch
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.clearGroup(root.group)
                    }
                }

                Text {
                    id: chevron
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.expanded ? "\uf106" : "\uf107"
                    color: root.headerHovered ? Theme.onSurfaceVariant : Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(9)
                }

                MouseArea {
                    id: headerTouch
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggle()
                }
            }

            // Collapsed previews ----------------------------------------
            Column {
                width: parent.width
                visible: !root.expanded

                Repeater {
                    model: root.group ? root.group.items.slice(0, 3) : []

                    delegate: Item {
                        id: previewRow
                        required property var modelData

                        width: content.width
                        height: 48

                        Rectangle {
                            anchors.fill: parent
                            color: previewTouch.containsMouse
                                   ? Theme.alpha(Theme.onSurface, 0.03) : "transparent"
                        }

                        MouseArea {
                            id: previewTouch
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.defaultActionFor(previewRow.modelData))
                                    root.invoke(previewRow.modelData.id, "default");
                                else
                                    root.toggle();
                            }
                        }

                        // Show the sender's avatar when the notification has
                        // one, so grouped messages do not all look like the app.
                        ClippingRectangle {
                            id: previewIcon
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.top: parent.top
                            anchors.topMargin: 8
                            width: 24
                            height: 24
                            radius: 6
                            color: Theme.alpha(Theme.secondary, 0.1)

                            readonly property string avatar: root.imageFor(previewRow.modelData)

                            Image {
                                id: previewIconImage
                                anchors.fill: parent
                                sourceSize.width: 24
                                sourceSize.height: 24
                                fillMode: Image.PreserveAspectCrop
                                source: previewIcon.avatar !== ""
                                        ? previewIcon.avatar
                                        : root.iconFromData(previewRow.modelData)
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: previewIconImage.status !== Image.Ready
                                text: "\uf0f3"
                                color: Theme.secondary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize(10)
                            }
                        }

                        Text {
                            id: previewClose
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.top: parent.top
                            anchors.topMargin: 12
                            text: "\uf00d"
                            color: previewCloseTouch.containsMouse ? Theme.primary : Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(9)

                            MouseArea {
                                id: previewCloseTouch
                                anchors.fill: parent
                                anchors.margins: -6
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.dismiss(previewRow.modelData.id)
                            }
                        }

                        Text {
                            id: previewTime
                            anchors.right: previewClose.left
                            anchors.rightMargin: 8
                            anchors.top: parent.top
                            anchors.topMargin: 9
                            text: root.timeAgo(previewRow.modelData.time)
                            color: Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                        }

                        Column {
                            anchors.left: previewIcon.right
                            anchors.leftMargin: 8
                            anchors.right: previewTime.left
                            anchors.rightMargin: 8
                            anchors.top: parent.top
                            anchors.topMargin: 6
                            spacing: 1

                            Text {
                                width: parent.width
                                text: previewRow.modelData.summary
                                color: Theme.onSurface
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSm
                                font.weight: Font.Medium
                            }

                            Text {
                                width: parent.width
                                visible: previewRow.modelData.body !== ""
                                text: previewRow.modelData.body
                                color: Theme.onSurfaceVariant
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontXs
                            }
                        }
                    }
                }

                Text {
                    width: parent.width
                    height: root.count > 3 ? 26 : 0
                    visible: root.count > 3
                    text: (root.count - 3) + " more"
                    color: moreTouch.containsMouse ? Theme.primary : Theme.outlineVariant
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs

                    MouseArea {
                        id: moreTouch
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.toggle()
                    }
                }
            }

            // Expanded rows ---------------------------------------------
            Column {
                width: parent.width
                visible: root.expanded

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.alpha(Theme.onSurface, 0.07)
                }

                Repeater {
                    model: root.expanded && root.group ? root.group.items : []

                    delegate: NotificationRow {
                        required property var modelData
                        required property int index
                        width: content.width
                        showSeparator: index > 0
                        notification: modelData
                        dismiss: root.dismiss
                        invoke: root.invoke
                    }
                }

                Item {
                    width: parent.width
                    height: 28

                    Rectangle {
                        anchors.top: parent.top
                        width: parent.width
                        height: 1
                        color: Theme.alpha(Theme.onSurface, 0.07)
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "Show less"
                        color: lessTouch.containsMouse ? Theme.primary : Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }

                    MouseArea {
                        id: lessTouch
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.toggle()
                    }
                }
            }
        }
    }
}
