import QtQuick
import Quickshell
import Quickshell.Wayland
import "../bar"
import "../core/DesktopCavaConfig.js" as DesktopCavaConfig
import "../services"

// Cava on the desktop: one bottom layer-shell surface per configured monitor.
// The bottom layer sits above the wallpaper and below normal windows, so
// windows cover the visualizer. Drawing, colours and retry behaviour all come
// from the shared bar Cava item, so both instances look identical.
Item {
    id: root

    property SettingsStore settings

    readonly property var displays: settings !== null
                                   && settings.desktopCavaDisplays
                                   ? settings.desktopCavaDisplays : ({})

    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            id: surface

            property var modelData
            readonly property var record: surface.modelData
                                         ? root.displays[surface.modelData.name]
                                         : null
            readonly property bool enabled: !!surface.record
                                            && surface.record.enabled !== false
            // A saved record can be partial, so read through clean values.
            readonly property var cfg: DesktopCavaConfig.clean(surface.record)
            // Keep the bars clear of the side edges in full-width mode.
            readonly property real sideMargin: Math.min(surface.cfg.sideMargin,
                                                        Math.max(0,
                                                                 (surface.width - 8) / 2))
            readonly property real span: surface.width - 2 * surface.sideMargin
            // Exact slot that makes the bars span the width inside the margins.
            readonly property real fitSlot: surface.cfg.bars > 1
                                            && surface.span > 1
                                            ? (surface.span - 1)
                                              / (surface.cfg.bars - 1)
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

            implicitHeight: cavaVisual.implicitHeight + surface.cfg.margin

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
                anchors.bottomMargin: surface.cfg.margin

                running: surface.visible

                bars: surface.cfg.bars
                barSlot: surface.cfg.fullWidth ? surface.fitSlot
                                               : surface.cfg.barWidth
                maxHeight: surface.cfg.height
                wave: surface.cfg.style === "wave"
                mirrored: surface.cfg.mirrored
                reversed: surface.cfg.reversed
                centered: surface.cfg.centered
                showWhenIdle: surface.cfg.showWhenIdle
            }
        }
    }
}
