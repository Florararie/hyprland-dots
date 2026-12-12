import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../core"

PanelWindow {
    id: root

    required property var toasts
    property var dismissToast: function (id) {}
    property var expireToast: function (id) {}
    property var invokeAction: function (id, actionId) {}
    property int toastTimeout: 5200
    property string toastPosition: "top-right"
    property bool showImages: true

    readonly property bool atBottom: toastPosition.indexOf("bottom") === 0
    readonly property bool atRight: toastPosition.indexOf("right") >= 0

    readonly property var targetScreen: {
        var screens = Quickshell.screens;
        var focused = Hyprland.focusedMonitor;
        if (focused) {
            for (var i = 0; i < screens.length; i++) {
                if (screens[i].name === focused.name)
                    return screens[i];
            }
        }
        return screens.length > 0 ? screens[0] : null;
    }

    screen: targetScreen

    anchors {
        top: !root.atBottom
        bottom: root.atBottom
        left: !root.atRight
        right: root.atRight
    }

    margins {
        top: root.atBottom ? 0 : Theme.barHeight + Theme.barMargin * 2 + 6
        bottom: root.atBottom ? 24 : 0
        left: root.atRight ? 0 : Theme.barMargin
        right: root.atRight ? Theme.barMargin : 0
    }

    implicitWidth: 352
    implicitHeight: Math.max(0, column.implicitHeight)
    color: "transparent"
    visible: toasts.length > 0
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-notifications"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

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

    function toastIconSource(data) {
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

    // Notification snapshots carry { id, label } action entries. The default
    // action is the body click, so it is not drawn as a chip as well.
    function toastActions(data, includeDefault) {
        if (!data || !data.actions)
            return [];
        var out = [];
        for (var i = 0; i < data.actions.length; i++) {
            var action = data.actions[i];
            var id = action.id !== undefined ? action.id : "";
            var label = action.label !== undefined ? String(action.label).trim() : "";
            if (id === "default" && !includeDefault)
                continue;
            out.push({ "id": id, "label": label === "" ? "Open" : label });
        }
        return out;
    }

    function imageSource(value) {
        if (!value)
            return "";
        if (value.indexOf("image://icon/") === 0) {
            var path = value.substring("image://icon/".length);
            if (path.charAt(0) === "/")
                return "file://" + path;
            if (path.indexOf("http://") === 0 || path.indexOf("https://") === 0)
                return path;
        }
        return value;
    }

    Column {
        id: column
        width: parent.width
        spacing: 8

        Repeater {
            model: root.toasts

            delegate: ClippingRectangle {
                id: card
                required property var modelData

                readonly property var toastData: modelData ? modelData : null
                readonly property bool critical: toastData !== null
                                                      && toastData.urgency === NotificationUrgency.Critical
                readonly property string imageUrl: toastData !== null
                                                   ? root.imageSource(toastData.image) : ""
                readonly property bool hasImage: root.showImages
                                                 && imageUrl !== ""
                                                 && imageUrl.indexOf("image://icon/") !== 0
                // Include the default action as a chip as well: Discord and
                // Vencord only send "default", and a visible button is the
                // clearest cue that the popup is actionable.
                readonly property var actionChips: root.toastActions(toastData, true).slice(0, 2)
                readonly property bool hasDefaultAction: {
                    var all = root.toastActions(toastData, true);
                    for (var i = 0; i < all.length; i++) {
                        if (all[i].id === "default")
                            return true;
                    }
                    return false;
                }

                width: column.width
                height: toastColumn.implicitHeight + 22
                radius: 12
                color: Theme.alpha(Theme.background, 0.98)
                border.width: 1
                border.color: card.critical
                              ? Theme.alpha(Theme.error, 0.45)
                              : Theme.alpha(Theme.primary, 0.28)

                opacity: 0
                scale: 0.97
                transformOrigin: root.atBottom
                                 ? (root.atRight ? Item.BottomRight : Item.BottomLeft)
                                 : (root.atRight ? Item.TopRight : Item.TopLeft)
                Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }
                Behavior on scale {
                    NumberAnimation {
                        duration: Theme.animNormal
                        easing.type: Easing.OutCubic
                    }
                }
                Component.onCompleted: {
                    opacity = 1;
                    scale = 1;
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    onEntered: dismissTimer.stop()
                    onExited: dismissTimer.restart()
                    onClicked: {
                        if (card.toastData === null)
                            return;
                        // Match the panel: a body click runs the notification's
                        // default action when it has one (Vencord's updater
                        // asks to be clicked to restart), otherwise it merely
                        // closes the popup.
                        if (card.hasDefaultAction)
                            root.invokeAction(card.toastData.id, "default");
                        else
                            root.dismissToast(card.toastData.id);
                    }
                }

                Rectangle {
                    id: appIcon
                    anchors.left: parent.left
                    anchors.leftMargin: 13
                    anchors.top: parent.top
                    anchors.topMargin: 11
                    width: 26
                    height: 26
                    radius: 7
                    color: Theme.alpha(Theme.secondary, 0.16)

                    Image {
                        id: appIconImage
                        anchors.centerIn: parent
                        width: 16
                        height: 16
                        sourceSize.width: 16
                        sourceSize.height: 16
                        source: root.toastIconSource(card.toastData)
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
                    visible: card.hasImage
                    anchors.right: parent.right
                    anchors.rightMargin: 11
                    anchors.top: parent.top
                    anchors.topMargin: 11
                    width: 36
                    height: 36
                    radius: 8
                    color: Theme.alpha(Theme.onSurface, 0.05)

                    Image {
                        anchors.fill: parent
                        source: card.hasImage ? card.imageUrl : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: false
                    }
                }

                Column {
                    id: toastColumn
                    anchors.left: appIcon.right
                    anchors.leftMargin: 10
                    anchors.right: card.hasImage ? thumbnail.left : parent.right
                    anchors.rightMargin: card.hasImage ? 10 : 12
                    anchors.top: parent.top
                    anchors.topMargin: 11
                    spacing: 3

                    Item {
                        width: parent.width
                        height: 14

                        Text {
                            anchors.left: parent.left
                            anchors.right: closeButton.left
                            anchors.rightMargin: 8
                            text: card.toastData && card.toastData.appName !== ""
                                  ? card.toastData.appName
                                  : "Notification"
                            color: Theme.primary
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                            font.weight: Font.DemiBold
                        }

                        Text {
                            id: closeButton
                            anchors.right: parent.right
                            text: "\uf00d"
                            color: Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -7
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (card.toastData !== null)
                                        root.dismissToast(card.toastData.id);
                                }
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        text: card.toastData ? card.toastData.summary : ""
                        color: Theme.onSurface
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontMd
                        font.weight: Font.Medium
                    }

                    Text {
                        width: parent.width
                        visible: card.toastData && card.toastData.body !== ""
                        text: card.toastData ? card.toastData.body : ""
                        color: Theme.onSurfaceVariant
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSm
                        lineHeight: 1.15
                    }

                    Flow {
                        width: parent.width
                        spacing: 5
                        visible: card.actionChips.length > 0

                        Repeater {
                            model: card.actionChips

                            delegate: Rectangle {
                                id: toastAction
                                required property var modelData

                                width: toastActionLabel.implicitWidth + 14
                                height: 21
                                radius: 6
                                color: toastActionTouch.containsMouse
                                       ? Theme.alpha(Theme.primary, 0.22)
                                       : Theme.alpha(Theme.primary, 0.1)

                                Text {
                                    id: toastActionLabel
                                    anchors.centerIn: parent
                                    text: toastAction.modelData.label
                                    color: Theme.primary
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontXs
                                    font.weight: Font.Medium
                                }

                                MouseArea {
                                    id: toastActionTouch
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (card.toastData !== null)
                                            root.invokeAction(card.toastData.id,
                                                              toastAction.modelData.id);
                                    }
                                }
                            }
                        }
                    }
                }

                Timer {
                    id: dismissTimer
                    interval: root.toastTimeout
                    running: true
                    onTriggered: {
                        if (card.toastData !== null)
                            root.expireToast(card.toastData.id);
                    }
                }
            }
        }
    }
}
