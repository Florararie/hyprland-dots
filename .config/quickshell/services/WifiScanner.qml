import QtQuick
import Quickshell.Networking

// One owner for the Wi-Fi radio scanner.
//
// Components ask for a scan window instead of toggling scannerEnabled directly:
// a lease keeps the scanner on for its owner and the radio is disabled only
// when the last lease ends. The reconnect ladder and the Network panel can
// then overlap without one cutting the other short.
//
// Lease time is counted by a timer rather than wall-clock dates, so a suspend
// pauses the window instead of expiring it in one jump.
Item {
    id: root

    visible: false
    width: 0
    height: 0

    readonly property var wifiDevice: {
        var devices = Networking.devices.values;
        for (var i = 0; i < devices.length; i++) {
            if (devices[i].type === DeviceType.Wifi)
                return devices[i];
        }
        return null;
    }

    // Owner name -> milliseconds remaining. A plain object keeps release and
    // expiry independent of how many components use the scanner.
    property var leases: ({})

    function acquire(owner, durationMs) {
        if (!owner || !wifiDevice)
            return false;
        var next = {};
        for (var key in leases)
            next[key] = leases[key];
        next[owner] = Math.max(1000, Math.round(Number(durationMs) || 15000));
        leases = next;
        wifiDevice.scannerEnabled = true;
        sweepTimer.start();
        return true;
    }

    function release(owner) {
        if (leases[owner] === undefined)
            return;
        var next = {};
        for (var key in leases) {
            if (key !== owner)
                next[key] = leases[key];
        }
        leases = next;
        if (!hasLeases())
            finish();
    }

    function hasLeases() {
        for (var key in leases)
            return true;
        return false;
    }

    function tick() {
        var next = {};
        for (var key in leases) {
            var remaining = leases[key] - sweepTimer.interval;
            if (remaining > 0)
                next[key] = remaining;
        }
        leases = next;
        if (!hasLeases())
            finish();
    }

    function finish() {
        leases = ({});
        sweepTimer.stop();
        if (wifiDevice)
            wifiDevice.scannerEnabled = false;
    }

    Timer {
        id: sweepTimer
        interval: 250
        repeat: true
        onTriggered: root.tick()
    }
}
