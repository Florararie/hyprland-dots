import QtQuick
import Quickshell.Networking

// Wi-Fi recovery without the panel.
//
// This machine runs IWD with `[Scan] DisablePeriodicScan=true`, so IWD never
// scans on its own. After a resume from suspend its one quick autoconnect
// attempt usually fails (the access point deauths the stale association) and
// the station then sits in `autoconnect_full` indefinitely. Opening the
// Network panel fixed it only because opening the panel requests a scan.
//
// A scan is the missing nudge: IWD retries its saved networks as soon as scan
// results arrive. While Wi-Fi is enabled but no link is up, ask for a few
// scans with a growing delay and stop; a successful connection, a radio
// toggle or the user joining a network ends the episode. Timers use the
// monotonic clock, so a ladder started before suspend resumes seconds after
// wake instead of firing while the machine is asleep.
Item {
    id: root

    // Roughly two seconds after wake, then far enough apart to let a sleeping
    // access point come back without hammering the radio while truly offline.
    readonly property var delays: [2000, 8000, 20000, 45000, 90000]

    property int attempt: 0
    // Scanner owner service. Each ladder step takes a short lease; cancelling
    // gives it back so a panel lease can keep the scan running.
    property var scanner: null

    readonly property var wifiDevice: {
        var devices = Networking.devices.values;
        for (var i = 0; i < devices.length; i++) {
            if (devices[i].type === DeviceType.Wifi)
                return devices[i];
        }
        return null;
    }

    readonly property bool linked: {
        if (!wifiDevice)
            return false;
        if (wifiDevice.connected)
            return true;
        var list = wifiDevice.networks.values;
        for (var i = 0; i < list.length; i++) {
            if (list[i].connected)
                return true;
        }
        return false;
    }

    // Only act on a settled disconnect: a device that is connecting or
    // disconnecting is already doing something, and would just fight us.
    readonly property bool waiting: Networking.wifiEnabled && wifiDevice !== null
                                    && !linked
                                    && wifiDevice.state === ConnectionState.Disconnected

    onWaitingChanged: {
        if (waiting) {
            attempt = 0;
            root.schedule();
        } else {
            root.cancel();
        }
    }

    Component.onCompleted: {
        if (waiting)
            root.schedule();
    }

    Timer {
        id: retryTimer
        repeat: false
        onTriggered: root.requestScan()
    }

    function schedule() {
        if (attempt >= delays.length)
            return;
        retryTimer.interval = delays[attempt];
        retryTimer.restart();
    }

    function requestScan() {
        if (!waiting) {
            root.cancel();
            return;
        }
        attempt += 1;
        // One scan is enough to wake IWD; the lease expires on its own and
        // leaves the radio on for any other owner.
        if (root.scanner)
            root.scanner.acquire("autoconnect", 5000);
        root.schedule();
    }

    function cancel() {
        attempt = 0;
        retryTimer.stop();
        if (root.scanner)
            root.scanner.release("autoconnect");
    }

    Component.onDestruction: if (root.scanner) root.scanner.release("autoconnect")
}
