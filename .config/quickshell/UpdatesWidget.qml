import QtQuick
import Quickshell
import Quickshell.Io
import "UpdateBackend.js" as UpdateBackend

BarButton {
    id: root

    property SettingsStore settings
    property int count: 0

    readonly property bool hideWhenZero: settings ? settings.hideUpdatesWhenZero : true
    readonly property int intervalMs: settings
                                       ? Math.max(1, settings.updateIntervalMinutes) * 60000
                                       : 30 * 60000

    visible: count > 0 || !hideWhenZero
    icon: "\uf021"
    label: count.toString()
    accent: Theme.warning
    labelSize: Theme.fontSm
    contentSpacing: 5
    horizontalPadding: 7
    iconSize: 12
    // Right click (and the periodic timer) starts a count check; spin the icon
    // for as long as that check is running.
    iconSpinning: check.running

    function refresh() {
        if (!check.running)
            check.running = true;
    }

    Timer {
        interval: root.intervalMs
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Process {
        id: check
        command: ["bash", "-c", UpdateBackend.checkScript, "updates", Quickshell.shellDir]

        stdout: StdioCollector {
            onStreamFinished: {
                var parsed = parseInt(text.trim());
                root.count = isNaN(parsed) ? 0 : parsed;
            }
        }
    }

    onClicked: Quickshell.execDetached(
        settings.terminalCommand().concat(["-e", "bash", "-c", UpdateBackend.runScript,
                                           "updates", Quickshell.shellDir]))

    onSecondaryClicked: root.refresh()
}
