import QtQuick
import "../core/SettingsCatalog.js" as Catalog
import "../core"

// Grouped page navigation. The page list lives in SettingsCatalog.js, so a
// page and its sidebar entry never drift apart.
Column {
    id: sidebar

    property var panelRef: null

    // Long page names (Accessibility, Notifications) would elide at a large
    // text scale, so give the column half of the extra text width back.
    width: 196 + Math.round(Math.max(0, Theme.fontSize(196) - 196) / 2)
    spacing: 2

    Repeater {
        model: Catalog.navGroups()

        delegate: Column {
            required property var modelData

            width: sidebar.width
            spacing: 2

            Text {
                width: parent.width
                height: 26
                topPadding: 8
                text: modelData.toUpperCase()
                color: Theme.alpha(Theme.onSurfaceVariant, 0.7)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(9)
                font.weight: Font.DemiBold
                font.letterSpacing: 1.4
            }

            Repeater {
                model: Catalog.pagesForNav(modelData)

                delegate: SettingsNavItem {
                    width: sidebar.width
                    panel: sidebar.panelRef
                    glyph: modelData.glyph
                    label: modelData.label
                    value: modelData.id
                }
            }
        }
    }

    Item { width: 1; height: 10 }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.alpha(Theme.onSurface, 0.06)
    }

    Text {
        width: parent.width
        topPadding: 10
        text: "Quickshell · Hyprland"
        color: Theme.outlineVariant
        wrapMode: Text.Wrap
        font.family: Theme.fontFamily
        font.pixelSize: Theme.uiHint
    }

    Text {
        width: parent.width
        topPadding: 1
        text: "Changes save automatically"
        color: Theme.alpha(Theme.outlineVariant, 0.7)
        wrapMode: Text.Wrap
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(9)
    }
}
