import QtQuick
import "../core"

Item {
    id: root

    property string icon: ""
    property string label: ""
    // Spoken label for icon-only buttons; falls back to `label`.
    property string accessibleName: ""
    property bool active: false
    property bool dimmed: false
    // Slash the icon when the underlying service is enabled but not linked.
    property bool iconStrikethrough: false
    property bool showDot: false
    // Spins the icon while background work is running (e.g. an update check).
    property bool iconSpinning: false
    property color accent: Theme.primary
    property int iconSize: 14
    property int labelSize: Theme.fontMd
    property int contentSpacing: 6
    property int horizontalPadding: 8

    // Hover brightens the text on dark plates and darkens it on light ones, so
    // the glyphs stay legible either way.
    readonly property color hoverColor: Theme.isLight
                                        ? Theme.mix(Theme.onSurface, "#000000", 0.35)
                                        : Theme.mix(Theme.onSurface, "#ffffff", 0.35)

    signal clicked()
    signal secondaryClicked()
    signal wheeled(int delta)

    implicitWidth: content.implicitWidth + horizontalPadding * 2
    implicitHeight: 28
    activeFocusOnTab: true

    Accessible.role: Accessible.Button
    Accessible.name: root.accessibleName !== "" ? root.accessibleName : root.label

    Keys.onPressed: function (event) {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter
                || event.key === Qt.Key_Space) {
            root.clicked();
            event.accepted = true;
        }
    }

    Rectangle {
        visible: root.activeFocus
        anchors.fill: parent
        anchors.margins: -2
        radius: Theme.buttonRadius + 2
        color: "transparent"
        border.width: 1
        border.color: Theme.alpha(root.accent, 0.8)
    }

    Rectangle {
        id: backing
        anchors.fill: parent
        radius: Theme.buttonRadius
        color: root.active
               ? Theme.alpha(root.accent, 0.15)
               : touch.containsMouse
                 ? Theme.overlay(0.065)
                 : "transparent"

        Behavior on color {
            ColorAnimation { duration: Theme.animFast }
        }
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: root.contentSpacing

        Text {
            id: iconLabel
            visible: root.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.icon
            color: root.active
                   ? root.accent
                   : root.dimmed
                     ? Theme.outlineVariant
                     : touch.containsMouse ? root.hoverColor : Theme.onSurface
            font.family: Theme.fontFamily
            font.pixelSize: root.iconSize
            font.weight: Font.Medium

            Behavior on color {
                ColorAnimation { duration: Theme.animFast }
            }

            NumberAnimation on rotation {
                running: root.iconSpinning
                from: 0
                to: 360
                duration: 800
                loops: Animation.Infinite
                easing.type: Easing.Linear
                onRunningChanged: {
                    if (!running) {
                        settle.from = iconLabel.rotation;
                        settle.start();
                    }
                }
            }

            // Ease back upright instead of snapping when the work finishes.
            NumberAnimation {
                id: settle
                target: iconLabel
                property: "rotation"
                to: 0
                duration: 260
                easing.type: Easing.OutCubic
            }

            Rectangle {
                visible: root.iconStrikethrough && root.icon !== ""
                anchors.centerIn: parent
                width: parent.width + 3
                height: 1.2
                radius: 0.6
                rotation: -45
                color: parent.color
            }
        }

        Text {
            visible: root.label !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: root.active
                   ? root.accent
                   : root.dimmed
                     ? Theme.outlineVariant
                     : touch.containsMouse ? root.hoverColor : Theme.onSurface
            font.family: Theme.fontFamily
            font.pixelSize: root.labelSize
            font.weight: Font.Medium

            Behavior on color {
                ColorAnimation { duration: Theme.animFast }
            }
        }
    }

    Rectangle {
        visible: root.showDot
        width: 5
        height: 5
        radius: 2.5
        color: Theme.primary
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 4
        anchors.rightMargin: 5
    }

    MouseArea {
        id: touch
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor

        onClicked: function (mouse) {
            if (mouse.button === Qt.RightButton)
                root.secondaryClicked();
            else
                root.clicked();
        }

        onWheel: function (wheel) {
            var delta = wheel.angleDelta.y > 0 ? 1 : -1;
            root.wheeled(delta);
        }
    }
}
