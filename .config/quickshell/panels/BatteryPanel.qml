import QtQuick
import Quickshell
import Quickshell.Services.UPower
import "../core"
import "../components"

Item {
    id: root

    implicitWidth: 344
    implicitHeight: content.implicitHeight + Theme.panelPadding * 2

    readonly property var device: UPower.displayDevice
    readonly property bool hasBattery: device !== null && device.isPresent
    readonly property int level: root.hasBattery ? Math.round(device.percentage) : 0
    readonly property bool charging: root.hasBattery
            && (device.state === UPowerDeviceState.Charging
                || device.state === UPowerDeviceState.PendingCharge
                || device.state === UPowerDeviceState.FullyCharged)
    readonly property bool profilesAvailable: typeof PowerProfiles.profile === "number"

    function duration(seconds) {
        var value = Number(seconds);
        if (!isFinite(value) || value <= 0)
            return "";
        var minutes = Math.round(value / 60);
        var hours = Math.floor(minutes / 60);
        var rest = minutes % 60;
        return hours > 0 ? hours + "h " + (rest < 10 ? "0" : "") + rest + "m"
                         : rest + "m";
    }

    readonly property string stateText: {
        if (!root.hasBattery)
            return "No battery detected";
        if (device.state === UPowerDeviceState.FullyCharged)
            return "Fully charged";
        if (root.charging) {
            var full = root.duration(device.timeToFull);
            return full !== "" ? "Charging · " + full + " to full" : "Charging";
        }
        if (device.state === UPowerDeviceState.PendingCharge)
            return "Waiting to charge";
        var left = root.duration(device.timeToEmpty);
        return left !== "" ? "On battery · " + left + " left" : "On battery";
    }

    readonly property string profileName: {
        if (!root.profilesAvailable)
            return "Unavailable";
        if (PowerProfiles.profile === PowerProfile.PowerSaver)
            return "Power saver";
        if (PowerProfiles.profile === PowerProfile.Performance)
            return "Performance";
        return "Balanced";
    }

    function setProfile(profile) {
        if (root.profilesAvailable)
            PowerProfiles.profile = profile;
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
        spacing: 12

        PanelHeader {
            width: parent.width
            title: "Power"
            meta: root.profilesAvailable ? root.profileName : ""
        }

        Item {
            width: parent.width
            height: root.hasBattery ? 62 : 0
            visible: root.hasBattery

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: root.level + "%"
                color: root.level <= 10 && !root.charging ? Theme.error : Theme.onSurface
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(34)
                font.weight: Font.DemiBold
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 92
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: root.stateText
                color: Theme.onSurfaceVariant
                wrapMode: Text.Wrap
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
            }
        }

        Row {
            width: parent.width
            spacing: 8
            visible: root.hasBattery

            Rectangle {
                width: (parent.width - 8) / 2
                height: 48
                radius: Theme.tileRadius
                color: Theme.alpha(Theme.onSurface, 0.035)
                border.width: 1
                border.color: Theme.alpha(Theme.onSurface, 0.06)

                Column {
                    anchors.centerIn: parent
                    spacing: 2

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "HEALTH"
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.letterSpacing: 0.8
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.device && root.device.healthSupported
                              ? Math.round(root.device.healthPercentage) + "%" : "—"
                        color: Theme.onSurface
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontMd
                        font.weight: Font.Medium
                    }
                }
            }

            Rectangle {
                width: (parent.width - 8) / 2
                height: 48
                radius: Theme.tileRadius
                color: Theme.alpha(Theme.onSurface, 0.035)
                border.width: 1
                border.color: Theme.alpha(Theme.onSurface, 0.06)

                Column {
                    anchors.centerIn: parent
                    spacing: 2

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "POWER DRAW"
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.letterSpacing: 0.8
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.device && root.device.changeRate !== undefined
                              ? Math.abs(root.device.changeRate).toFixed(1) + " W" : "—"
                        color: Theme.onSurface
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontMd
                        font.weight: Font.Medium
                    }
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.08)
        }

        Text {
            text: "POWER MODE"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            font.weight: Font.DemiBold
            font.letterSpacing: 1
        }

        Row {
            width: parent.width
            spacing: 6
            visible: root.profilesAvailable

            Repeater {
                model: [
                    { "label": "Saver", "value": PowerProfile.PowerSaver, "glyph": "\uf06c" },
                    { "label": "Balanced", "value": PowerProfile.Balanced, "glyph": "\uf24e" },
                    { "label": "Performance", "value": PowerProfile.Performance, "glyph": "\uf0e7" }
                ]

                delegate: Rectangle {
                    id: chip
                    required property var modelData

                    readonly property bool current: root.profilesAvailable
                                                    && PowerProfiles.profile === modelData.value

                    width: (content.width - 12) / 3
                    height: 54
                    radius: Theme.tileRadius
                    color: chip.current
                           ? Theme.alpha(Theme.primary, 0.16)
                           : chipTouch.containsMouse
                             ? Theme.alpha(Theme.onSurface, 0.06)
                             : Theme.alpha(Theme.onSurface, 0.03)
                    border.width: 1
                    border.color: chip.current
                                  ? Theme.alpha(Theme.primary, 0.45)
                                  : Theme.alpha(Theme.onSurface, 0.07)

                    Behavior on color {
                        ColorAnimation { duration: Theme.animFast }
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: 3

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: chip.modelData.glyph
                            color: chip.current ? Theme.primary : Theme.onSurfaceVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(14)
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: chip.modelData.label
                            color: chip.current ? Theme.primary : Theme.onSurface
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                        }
                    }

                    MouseArea {
                        id: chipTouch
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.setProfile(chip.modelData.value)
                    }
                }
            }
        }

        Text {
            width: parent.width
            visible: !root.profilesAvailable
            text: "Install power-profiles-daemon to switch power modes"
            color: Theme.outlineVariant
            wrapMode: Text.Wrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }
}
