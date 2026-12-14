import QtQuick
import Quickshell
import Quickshell.Io
import "../core"

Item {
    id: root

    property int bars: 32
    property int maxHeight: 26
    property bool wave: false
    property bool mirrored: false
    property bool reversed: false
    property bool centered: true
    property bool showWhenIdle: true
    // Bound to bar visibility so a hidden bar stops the 60 fps spectrum.
    property bool running: true
    // Pixels per bar. The bar uses the compact default; the desktop
    // visualizer passes a larger slot so it spreads across the screen.
    property real barSlot: 4

    readonly property int spectrumBands: root.mirrored ? Math.max(1, Math.ceil(root.bars / 2))
                                                        : root.bars
    readonly property int displayBars: root.bars
    // Keep the module the same width no matter how many bars are drawn.
    readonly property real slot: displayBars > 0
                                 ? (root.bars * root.barSlot - (root.barSlot - 1))
                                   / displayBars : 0
    readonly property real barWidth: Math.max(1, slot * 0.62)
    readonly property real gap: Math.max(1, slot - barWidth)
    readonly property real stage: Math.max(1, root.maxHeight)
    readonly property bool active: root.peak > 0.0015

    property real peak: 0

    implicitWidth: displayBars > 0
                   ? root.bars * root.barSlot - (root.barSlot - 1) : 0
    implicitHeight: root.maxHeight + 4
    visible: root.showWhenIdle || root.active

    // cava prints one ASCII frame per line: levels separated by ';' and scaled
    // to ascii_max_range (1000) in cava.conf. This replaces Noctalia's custom
    // PwAudioSpectrum so the module also works with stock Quickshell.
    property var levels: []
    property bool spectrumEnabled: true
    // Retries are bounded and spaced out: a crashing or unavailable cava must
    // not respawn forever. A run that stays up long enough clears the count, so
    // a later audio-server restart still gets a fresh retry budget.
    readonly property int maxRestarts: 4
    readonly property int restartBaseDelay: 1500
    property int restartAttempt: 0
    property bool cavaAvailable: false

    // A missing binary makes Process fail without emitting onExited, so ask a
    // shell once whether cava is on PATH before starting it.
    Process {
        id: cavaProbe
        command: ["sh", "-c", "command -v cava >/dev/null 2>&1"]
        running: true
        onExited: function (exitCode) {
            root.cavaAvailable = exitCode === 0;
            if (!root.cavaAvailable)
                root.spectrumEnabled = false;
        }
    }

    Process {
        id: spectrumProcess
        running: root.running && root.spectrumEnabled && root.cavaAvailable
        command: ["cava", "-p", Quickshell.shellPath("cava.conf")]
        stdout: SplitParser {
            onRead: function(line) { root.consume(line) }
        }
        onExited: function (exitCode) {
            if (!root.running)
                return;
            if (exitCode === 126 || exitCode === 127) {
                root.spectrumEnabled = false;
                return;
            }
            if (root.restartAttempt >= root.maxRestarts) {
                root.spectrumEnabled = false;
                return;
            }
            root.restartAttempt += 1;
            root.spectrumEnabled = false;
            restartTimer.interval = Math.min(15000, root.restartBaseDelay
                                             * Math.pow(2, root.restartAttempt - 1));
            restartTimer.restart();
        }
    }

    Timer {
        id: restartTimer
        onTriggered: {
            if (root.running)
                root.spectrumEnabled = true;
        }
    }

    // Reaching 15 seconds of output means cava is working, not crash-looping.
    Timer {
        id: stableTimer
        interval: 15000
        running: spectrumProcess.running
        onTriggered: root.restartAttempt = 0
    }

    // Hiding the bar stops cava; showing it starts a new retry budget.
    onRunningChanged: {
        if (!root.running) {
            restartTimer.stop();
            return;
        }
        root.restartAttempt = 0;
        root.spectrumEnabled = true;
    }

    function consume(line) {
        if (!line)
            return;

        var parts = line.split(";");
        var next = [];
        for (var i = 0; i < parts.length; i++) {
            if (parts[i] === "")
                continue;
            var value = Number(parts[i]);
            if (isNaN(value))
                continue;
            next.push(Math.max(0, Math.min(1, value / 1000)));
        }
        if (next.length > 0)
            root.levels = next;
    }

    function valueAt(index) {
        var count = root.spectrumBands;
        var source = root.levels;
        if (count <= 0 || index < 0 || index >= count || source.length === 0)
            return 0;

        // Average the source bands in this display band's slice so the fixed
        // 64-band cava feed still drives fewer bars (or a mirrored spectrum).
        var start = Math.floor(index * source.length / count);
        var end = Math.min(source.length,
                           Math.max(start + 1,
                                    Math.floor((index + 1) * source.length / count)));
        var total = 0;
        for (var i = start; i < end; i++)
            total += source[i];
        return total / Math.max(1, end - start);
    }

    // Mirroring reads the bands outward from the middle; reversing flips the
    // spectrum so bass can sit on either side.
    function bandValue(displayIndex) {
        var count = root.spectrumBands;
        var baseIndex = displayIndex;
        if (root.mirrored)
            baseIndex = displayIndex < count ? count - 1 - displayIndex
                                             : displayIndex - count;
        var valueIndex = root.reversed ? count - 1 - baseIndex : baseIndex;
        return root.valueAt(valueIndex);
    }

    Timer {
        interval: 200
        running: root.running
        repeat: true
        onTriggered: {
            var values = root.levels;
            var top = 0;
            for (var i = 0; i < values.length; i++)
                top = Math.max(top, values[i]);
            root.peak = top;
        }
    }

    // Bars ---------------------------------------------------------------
    Repeater {
        model: root.wave ? 0 : root.displayBars

        delegate: Rectangle {
            id: bar
            readonly property real level: root.bandValue(index)
            readonly property real levelHeight: 3 + Math.pow(level, 0.62)
                                                 * (root.stage - 3)

            visible: index < root.displayBars
            x: index * (root.barWidth + root.gap)
            width: root.barWidth
            height: Math.min(root.stage, levelHeight)
            y: root.centered
               ? (root.implicitHeight - height) / 2
               : root.implicitHeight - 2 - height
            radius: Math.min(1.5, width / 2)
            opacity: 0.9
            color: Theme.mix(Theme.secondary, Theme.primary,
                             root.displayBars > 1
                             ? index / (root.displayBars - 1) : 0)

            Behavior on height {
                NumberAnimation {
                    duration: Theme.reduceMotion ? 0 : 70
                    easing.type: Easing.OutQuad
                }
            }
        }
    }

    // Wave ---------------------------------------------------------------
    Canvas {
        id: waveCanvas
        anchors.fill: parent
        visible: root.wave
        opacity: 0.95

        onPaint: {
            var ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);

            var w = width;
            var h = height;
            var count = root.displayBars;
            if (count < 2)
                return;

            var points = [];
            for (var i = 0; i < count; i++) {
                // Lift valleys so the silhouette reads as one rolling wave.
                var level = 0.10 + Math.pow(root.bandValue(i), 0.7) * 0.9;
                points.push({
                    "x": (i + 0.5) / count * w,
                    "y": root.centered
                         ? h / 2 - level * (root.stage / 2)
                         : h - 2 - level * (root.stage - 3)
                });
            }

            // Taper the ends into the baseline.
            if (root.centered) {
                points[0].y = h / 2;
                points[count - 1].y = h / 2;
            } else {
                points[0].y = h - 2;
                points[count - 1].y = h - 2;
            }

            var gradient = ctx.createLinearGradient(0, 0, w, 0);
            gradient.addColorStop(0, Theme.secondary);
            gradient.addColorStop(1, Theme.primary);

            ctx.beginPath();
            if (root.centered) {
                ctx.moveTo(points[0].x, h / 2);
            } else {
                ctx.moveTo(points[0].x, h - 2);
            }
            ctx.lineTo(points[0].x, points[0].y);

            for (var p = 1; p < points.length - 1; p++) {
                var midX = (points[p].x + points[p + 1].x) / 2;
                var midY = (points[p].y + points[p + 1].y) / 2;
                ctx.quadraticCurveTo(points[p].x, points[p].y, midX, midY);
            }
            var last = points[points.length - 1];
            ctx.lineTo(last.x, last.y);
            if (root.centered)
                ctx.lineTo(last.x, h / 2);
            else
                ctx.lineTo(last.x, h - 2);
            ctx.closePath();

            var fill = ctx.createLinearGradient(0, 0, w, 0);
            fill.addColorStop(0, Theme.alpha(Theme.secondary, 0.35));
            fill.addColorStop(1, Theme.alpha(Theme.primary, 0.35));
            ctx.fillStyle = fill;
            ctx.fill();

            ctx.beginPath();
            ctx.moveTo(points[0].x, points[0].y);
            for (var q = 1; q < points.length - 1; q++) {
                var mx = (points[q].x + points[q + 1].x) / 2;
                var my = (points[q].y + points[q + 1].y) / 2;
                ctx.quadraticCurveTo(points[q].x, points[q].y, mx, my);
            }
            ctx.lineTo(last.x, last.y);
            ctx.strokeStyle = gradient;
            ctx.lineWidth = 2;
            ctx.lineJoin = "round";
            ctx.lineCap = "round";
            ctx.stroke();
        }
    }

    Timer {
        interval: 33
        running: root.running && root.wave && root.visible
        repeat: true
        onTriggered: waveCanvas.requestPaint()
    }
}
