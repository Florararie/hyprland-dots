import QtQuick
import Quickshell
import Quickshell.Wayland
import "../bar"
import "../services"

// Cava on the desktop: one bottom layer-shell surface per monitor. The bottom
// layer sits above the wallpaper and below normal windows, so windows cover
// the visualizer. Drawing, colours and retry behaviour all come from the
// shared bar Cava item, so both instances look identical.
Item {
    id: root

    property SettingsStore settings

    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            id: surface

            property var modelData

            readonly property bool enabled: root.settings !== null
                                            && root.settings.desktopCavaEnabled
            readonly property int edgeMargin: root.settings !== null
                                              ? root.settings.desktopCavaMargin
                                              : 32
            readonly property int barCount: root.settings !== null
                                            ? root.settings.desktopCavaBars : 64
            readonly property bool fullWidth: root.settings === null
                                              || root.settings.desktopCavaFullWidth
            // Exact slot that makes the bars span the whole surface width.
            readonly property real fitSlot: surface.width > 1
                                            && surface.barCount > 1
                                            ? (surface.width - 1)
                                              / (surface.barCount - 1)
                                            : 10

            screen: surface.modelData
            visible: surface.enabled
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            focusable: false
            aboveWindows: false

            anchors {
                left: true
                right: true
                bottom: true
            }

            implicitHeight: cavaVisual.implicitHeight + surface.edgeMargin

            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "quickshell-desktop-cava"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            // Only the visualizer takes input; the rest of the strip stays
            // click-through to the desktop.
            mask: Region { item: cavaVisual }

            Cava {
                id: cavaVisual
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: surface.edgeMargin

                running: surface.visible

                bars: surface.barCount
                barSlot: surface.fullWidth
                         ? surface.fitSlot
                         : (root.settings !== null
                            ? root.settings.desktopCavaBarWidth : 10)
                maxHeight: root.settings !== null
                           ? root.settings.desktopCavaHeight : 96
                wave: root.settings !== null
                      && root.settings.desktopCavaStyle === "wave"
                mirrored: root.settings !== null
                          && root.settings.desktopCavaMirrored
                reversed: root.settings !== null
                          && root.settings.desktopCavaReversed
                centered: root.settings !== null
                          && root.settings.desktopCavaCentered
                showWhenIdle: root.settings === null
                              || root.settings.desktopCavaShowWhenIdle
            }
        }
    }
}
