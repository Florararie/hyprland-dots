import QtQuick
import Quickshell
import Quickshell.Services.UPower
import "../core"

// Battery percentage when the machine has one. On a desktop with no battery
// the same module falls back to the active power profile, so the module is
// still useful instead of disappearing.
BarButton {
    id: root

    signal opened()

    readonly property var device: UPower.displayDevice
    readonly property bool hasBattery: device !== null && device.isPresent
    readonly property int level: root.hasBattery ? Math.round(device.percentage) : 0
    readonly property bool charging: root.hasBattery
            && (device.state === UPowerDeviceState.Charging
                || device.state === UPowerDeviceState.PendingCharge
                || device.state === UPowerDeviceState.FullyCharged)
    readonly property bool profilesAvailable: typeof PowerProfiles.profile === "number"
    readonly property int profile: root.profilesAvailable ? PowerProfiles.profile
                                                          : PowerProfile.Balanced

    readonly property string batteryIcon: {
        if (root.charging)
            return "\uf0e7";
        if (root.level >= 90)
            return "\uf240";
        if (root.level >= 65)
            return "\uf241";
        if (root.level >= 40)
            return "\uf242";
        if (root.level >= 15)
            return "\uf243";
        return "\uf244";
    }

    readonly property string profileIcon: {
        if (root.profile === PowerProfile.PowerSaver)
            return "\uf06c";
        if (root.profile === PowerProfile.Performance)
            return "\uf0e7";
        return "\uf24e";
    }

    readonly property string profileLabel: {
        if (root.profile === PowerProfile.PowerSaver)
            return "Saver";
        if (root.profile === PowerProfile.Performance)
            return "Perf";
        return "Bal";
    }

    visible: root.hasBattery || root.profilesAvailable
    icon: root.hasBattery ? root.batteryIcon : root.profileIcon
    label: root.hasBattery ? root.level + "%"
                           : (root.profilesAvailable ? root.profileLabel : "")
    active: root.hasBattery ? root.charging : root.profile !== PowerProfile.Balanced
    accent: root.hasBattery && root.level <= 10 && !root.charging
            ? Theme.error : Theme.primary
    labelSize: Theme.fontSm
    iconSize: 13
    contentSpacing: 4
    horizontalPadding: 7

    onClicked: root.opened()
}
