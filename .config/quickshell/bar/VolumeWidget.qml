import QtQuick
import Quickshell.Services.Pipewire
import "../core"

BarButton {
    id: root

    signal opened()

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink && sink.audio ? sink.audio : null
    readonly property real level: audio ? audio.volume : 0
    readonly property bool muted: audio ? audio.muted : false

    icon: muted || level <= 0.001
          ? "\uf026"
          : level < 0.34 ? "\uf027" : "\uf028"
    dimmed: muted
    horizontalPadding: 7
    iconSize: 14

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    onClicked: root.opened()
    onSecondaryClicked: {
        if (root.audio)
            root.audio.muted = !root.audio.muted;
    }
    onWheeled: function (delta) {
        if (!root.audio)
            return;
        root.audio.volume = Theme.clamp(root.audio.volume + delta * 0.02, 0, 1.2);
    }
}
