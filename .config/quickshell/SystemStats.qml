import QtQuick
import Quickshell
import Quickshell.Io

// Lightweight system monitor. One /proc read every two seconds feeds the CPU,
// memory and network modules; the disk figure is refreshed much less often
// because `df` is the expensive part. All values are plain numbers so widgets
// can bind without knowing where they came from.
Item {
    id: root

    property real cpuPercent: 0
    property real memUsedKb: 0
    property real memTotalKb: 0
    property real diskUsedBytes: 0
    property real diskTotalBytes: 0
    property real rxRate: 0
    property real txRate: 0
    property bool sampled: false

    readonly property real memPercent: memTotalKb > 0
                                       ? Math.min(100, memUsedKb / memTotalKb * 100) : 0
    readonly property real diskPercent: diskTotalBytes > 0
                                        ? Math.min(100, diskUsedBytes / diskTotalBytes * 100) : 0

    property real lastCpuTotal: 0
    property real lastCpuIdle: 0
    property real lastRxBytes: -1
    property real lastTxBytes: -1
    property double lastSampleTime: 0
    property double lastDiskTime: 0

    function reset() {
        root.lastCpuTotal = 0;
        root.lastCpuIdle = 0;
        root.lastRxBytes = -1;
        root.lastTxBytes = -1;
        root.lastSampleTime = 0;
    }

    function formatBytes(value) {
        var number = Number(value);
        if (!isFinite(number) || number < 0)
            number = 0;
        if (number < 1024)
            return number.toFixed(0) + " B";
        if (number < 1024 * 1024)
            return (number / 1024).toFixed(0) + " KiB";
        if (number < 1024 * 1024 * 1024)
            return (number / (1024 * 1024)).toFixed(1) + " MiB";
        return (number / (1024 * 1024 * 1024)).toFixed(1) + " GiB";
    }

    function formatRate(value) {
        var number = Number(value);
        if (!isFinite(number) || number < 1)
            return "0 B/s";
        return root.formatBytes(number) + "/s";
    }

    function consume(text) {
        var lines = String(text).split("\n");
        var cpuTotal = -1;
        var cpuIdle = -1;
        var memTotal = -1;
        var memAvailable = -1;
        var rx = 0;
        var tx = 0;
        var inNet = false;

        for (var i = 0; i < lines.length; i++) {
            var line = lines[i];
            if (line.indexOf("cpu ") === 0) {
                var parts = line.trim().split(/\s+/);
                var total = 0;
                for (var p = 1; p < parts.length; p++)
                    total += Number(parts[p]) || 0;
                cpuTotal = total;
                // field 5 is idle, field 6 is iowait (both count as idle)
                cpuIdle = (Number(parts[4]) || 0) + (Number(parts[5]) || 0);
                continue;
            }
            if (line.indexOf("MemTotal:") === 0) {
                memTotal = Number(line.replace(/[^0-9]/g, "")) || 0;
                continue;
            }
            if (line.indexOf("MemAvailable:") === 0) {
                memAvailable = Number(line.replace(/[^0-9]/g, "")) || 0;
                continue;
            }
            if (line.indexOf("Inter-|") === 0) {
                inNet = true;
                continue;
            }
            if (inNet) {
                var colon = line.indexOf(":");
                if (colon < 0)
                    continue;
                var name = line.substring(0, colon).trim();
                if (name === "" || name === "lo")
                    continue;
                var fields = line.substring(colon + 1).trim().split(/\s+/);
                if (fields.length < 9)
                    continue;
                rx += Number(fields[0]) || 0;
                tx += Number(fields[8]) || 0;
            }
        }

        var now = Date.now();
        if (cpuTotal >= 0 && root.lastCpuTotal > 0) {
            var totalDelta = cpuTotal - root.lastCpuTotal;
            var idleDelta = cpuIdle - root.lastCpuIdle;
            if (totalDelta > 0)
                root.cpuPercent = Math.max(0, Math.min(100,
                    (1 - idleDelta / totalDelta) * 100));
        }
        if (cpuTotal >= 0) {
            root.lastCpuTotal = cpuTotal;
            root.lastCpuIdle = cpuIdle;
        }

        if (memTotal >= 0) {
            root.memTotalKb = memTotal;
            root.memUsedKb = Math.max(0, memTotal - (memAvailable >= 0 ? memAvailable : 0));
        }

        if (root.lastRxBytes >= 0 && root.lastSampleTime > 0) {
            var seconds = (now - root.lastSampleTime) / 1000;
            if (seconds > 0.2 && seconds < 15) {
                root.rxRate = Math.max(0, (rx - root.lastRxBytes) / seconds);
                root.txRate = Math.max(0, (tx - root.lastTxBytes) / seconds);
            }
        }
        root.lastRxBytes = rx;
        root.lastTxBytes = tx;
        root.lastSampleTime = now;
        root.sampled = true;
    }

    function consumeDisk(text) {
        var parts = String(text).trim().split(/\s+/);
        if (parts.length < 2)
            return;
        root.diskUsedBytes = Number(parts[0]) || 0;
        root.diskTotalBytes = Number(parts[1]) || 0;
    }

    Process {
        id: sampler
        command: ["sh", "-c", "cat /proc/stat /proc/meminfo /proc/net/dev"]
        stdout: StdioCollector {
            onStreamFinished: root.consume(text)
        }
    }

    Process {
        id: diskSampler
        command: ["sh", "-c", "df -B1 --output=used,size / 2>/dev/null | tail -n 1"]
        stdout: StdioCollector {
            onStreamFinished: root.consumeDisk(text)
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: sampler.running = true
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: diskSampler.running = true
    }
}
