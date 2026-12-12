import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import "../core"
import "../services"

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
    readonly property int edgeMargin: settings ? settings.osdMargins : 10

    // Pointer position in global layout coordinates, refreshed when the OSD
    // is about to show. Follows the pointer unless osdMonitor names another
    // screen ("focused" or an exact monitor name).
    property real pointerX: -1
    property real pointerY: -1
    property string pendingMode: ""

    readonly property bool followsPointer: {
        var value = settings ? String(settings.osdMonitor).trim().toLowerCase() : "";
        return value === "" || value === "pointer";
    }

    function screenByName(name) {
        var screens = Quickshell.screens;
        for (var i = 0; i < screens.length; i++) {
            if (screens[i].name === name)
                return screens[i];
        }
        return null;
    }

    function focusedScreen() {
        var focused = Hyprland.focusedMonitor;
        if (focused) {
            var match = osd.screenByName(focused.name);
            if (match)
                return match;
        }
        var screens = Quickshell.screens;
        return screens.length > 0 ? screens[0] : null;
    }

    function screenAt(x, y) {
        var screens = Quickshell.screens;
        for (var i = 0; i < screens.length; i++) {
            var info = screens[i];
            if (x >= info.x && x < info.x + info.width
                && y >= info.y && y < info.y + info.height)
                return info;
        }
        return null;
    }

    readonly property var targetScreen: {
        var value = settings ? String(settings.osdMonitor).trim() : "";
        var lower = value.toLowerCase();
        if (lower !== "" && lower !== "pointer") {
            if (lower === "focused")
                return osd.focusedScreen();
            var named = osd.screenByName(value);
            if (named)
                return named;
        }
        if (osd.followsPointer) {
            var under = osd.screenAt(osd.pointerX, osd.pointerY);
            if (under)
                return under;
        }
        return osd.focusedScreen();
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
                         : Theme.barMargin + Theme.barHeight) + osd.edgeMargin
             : 0
        bottom: osd.onTop ? 0 : osd.edgeMargin
        left: osd.onLeft ? osd.edgeMargin : 0
        right: osd.onLeft ? 0 : osd.edgeMargin
    }

    implicitWidth: 300
    implicitHeight: 56
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    visible: false

    WlrLayershell.layer: settings && settings.osdLayer === "top"
                         ? WlrLayer.Top : WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-osd"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    function present(nextMode) {
        mode = nextMode;
        visible = true;
        hideTimer.restart();
    }

    function show(nextMode) {
        if (!armed)
            return;
        if (osd.followsPointer) {
            osd.pendingMode = nextMode;
            cursorProc.exec(["hyprctl", "-j", "cursorpos"]);
            return;
        }
        osd.present(nextMode);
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
        id: cursorProc
        stdout: StdioCollector {
            onStreamFinished: {
                var moved = false;
                try {
                    var point = JSON.parse(text);
                    if (typeof point.x === "number" && typeof point.y === "number") {
                        osd.pointerX = point.x;
                        osd.pointerY = point.y;
                        moved = true;
                    }
                } catch (error) {
                    moved = false;
                }
                if (!moved) {
                    // Fall back to the focused screen rather than dropping the
                    // OSD if hyprctl is unavailable.
                    osd.pointerX = -1;
                    osd.pointerY = -1;
                }
                if (osd.pendingMode !== "") {
                    var next = osd.pendingMode;
                    osd.pendingMode = "";
                    osd.present(next);
                }
            }
        }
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
                font.pixelSize: Theme.fontSize(19)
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
