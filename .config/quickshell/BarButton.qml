import QtQuick

Item {
    id: root

    property string icon: ""
    property string label: ""
    property bool active: false
    property bool dimmed: false
    property bool showDot: false
    // Spins the icon while background work is running (e.g. an update check).
    property bool iconSpinning: false
    property color accent: Theme.primary
    property int iconSize: 14
    property int labelSize: Theme.fontMd
    property int contentSpacing: 6
    property int horizontalPadding: 8
    property int wheelStep: 0

    signal clicked()
    signal secondaryClicked()
    signal wheeled(int delta)

    implicitWidth: content.implicitWidth + horizontalPadding * 2
    implicitHeight: 28

    Rectangle {
        id: backing
        anchors.fill: parent
        radius: Theme.buttonRadius
        color: root.active
               ? Theme.alpha(root.accent, 0.15)
               : touch.containsMouse
                 ? Theme.alpha(Theme.onSurface, 0.065)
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
                     : touch.containsMouse ? Theme.mix(Theme.onSurface, "#ffffff", 0.35) : Theme.onSurface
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
        }

        Text {
            visible: root.label !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: root.active
                   ? root.accent
                   : root.dimmed
                     ? Theme.outlineVariant
                     : touch.containsMouse ? Theme.mix(Theme.onSurface, "#ffffff", 0.35) : Theme.onSurface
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
