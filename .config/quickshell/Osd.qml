import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire

PanelWindow {
    id: osd

    property SettingsStore settings
    property string mode: "volume"
    property bool armed: false
    property real brightnessLevel: 0.5

    readonly property bool isMic: mode === "mic"
    readonly property bool isBrightness: mode === "brightness"
    readonly property bool onTop: !settings || settings.osdPosition.indexOf("top") === 0
    readonly property bool onLeft: settings !== null
                                   && settings.osdPosition.indexOf("left") >= 0

    readonly property var targetScreen: {
        var screens = Quickshell.screens;
        var focused = Hyprland.focusedMonitor;
        if (focused) {
            for (var i = 0; i < screens.length; i++) {
                if (screens[i].name === focused.name)
                    return screens[i];
            }
        }
        return screens.length > 0 ? screens[0] : null;
    }

    screen: targetScreen

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var sinkAudio: sink && sink.audio ? sink.audio : null
    readonly property var sourceAudio: source && source.audio ? source.audio : null
    readonly property var audio: isMic ? sourceAudio : sinkAudio
    readonly property real level: osd.isBrightness
                                 ? osd.brightnessLevel
                                 : audio ? audio.volume : 0
    readonly property bool muted: !osd.isBrightness && audio ? audio.muted : false

    anchors {
        top: osd.onTop
        bottom: !osd.onTop
        left: osd.onLeft
        right: !osd.onLeft
    }

    margins {
        top: osd.onTop
             ? (settings ? settings.marginTop + settings.barHeight
                         : Theme.barMargin + Theme.barHeight) + 10
             : 0
        bottom: osd.onTop ? 0
                          : (settings ? settings.marginBottom : Theme.barMargin)
        left: osd.onLeft ? (settings ? settings.marginLeft : Theme.barMargin) : 0
        right: osd.onLeft ? 0 : (settings ? settings.marginRight : Theme.barMargin)
    }

    implicitWidth: 300
    implicitHeight: 56
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-osd"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    function show(nextMode) {
        if (!armed)
            return;
        mode = nextMode;
        visible = true;
        hideTimer.restart();
    }

    // Used by IPC so scripts can preview the OSD without touching audio.
    function preview(nextMode) {
        armed = true;
        show(nextMode);
    }

    function showBrightness() {
        armed = true;
        brightnessProc.exec(["sh", "-c",
                             "brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%'"]);
    }

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource]
    }

    Connections {
        target: osd.sinkAudio
        function onVolumeChanged() { osd.show("volume"); }
        function onMutedChanged() { osd.show("volume"); }
    }

    Connections {
        target: osd.sourceAudio
        function onVolumeChanged() { osd.show("mic"); }
        function onMutedChanged() { osd.show("mic"); }
    }

    Process {
        id: brightnessProc
        stdout: StdioCollector {
            id: brightnessOut
        }
        onExited: {
            var value = parseFloat(brightnessOut.text);
            if (!isNaN(value)) {
                osd.brightnessLevel = Theme.clamp(value / 100, 0, 1);
                osd.show("brightness");
            }
        }
    }

    Timer {
        interval: 1400
        running: true
        repeat: false
        onTriggered: osd.armed = true
    }

    Timer {
        id: hideTimer
        interval: settings ? settings.osdTimeout : 1800
        onTriggered: osd.visible = false
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: 13
        color: Theme.alpha(Theme.background, 0.97)
        border.width: 1
        border.color: Theme.alpha(osd.isBrightness ? Theme.warning : Theme.primary, 0.32)

        opacity: osd.visible ? 1 : 0
        scale: osd.visible ? 1 : 0.95
        transformOrigin: osd.onTop
                         ? (osd.onLeft ? Item.TopLeft : Item.TopRight)
                         : (osd.onLeft ? Item.BottomLeft : Item.BottomRight)
        Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.animNormal
                easing.type: Easing.OutCubic
            }
        }

        Item {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16

            Text {
                id: osdIcon
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: osd.isBrightness
                      ? "\uf185"
                      : osd.isMic
                        ? (osd.muted ? "\uf131" : "\uf130")
                        : (osd.muted || osd.level <= 0.001
                           ? "\uf026"
                           : osd.level < 0.5 ? "\uf027" : "\uf028")
                color: osd.isBrightness
                       ? Theme.warning
                       : osd.muted ? Theme.outlineVariant : osd.isMic ? Theme.secondary : Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: 19
            }

            Item {
                anchors.left: osdIcon.right
                anchors.leftMargin: 12
                anchors.right: osdValue.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                height: 6

                Rectangle {
                    anchors.fill: parent
                    radius: 3
                    color: Theme.alpha(Theme.onSurface, 0.12)
                }

                Rectangle {
                    width: parent.width * Theme.clamp(osd.level, 0, 1)
                    height: parent.height
                    radius: 3
                    color: osd.muted
                           ? Theme.outlineVariant
                           : osd.isBrightness ? Theme.warning
                                              : osd.isMic ? Theme.secondary : Theme.primary

                    Behavior on width {
                        NumberAnimation {
                            duration: Theme.animFast
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }

            Text {
                id: osdValue
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 50
                horizontalAlignment: Text.AlignRight
                text: osd.muted ? "Muted" : Math.round(osd.level * 100) + "%"
                color: osd.muted ? Theme.outlineVariant : Theme.onSurface
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
                font.weight: Font.Medium
            }
        }
    }
}
