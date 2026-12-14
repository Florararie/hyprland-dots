import QtQuick
import "../core"
import "../bar"

// Bar page: what the bar does, how it is composed, and the defaults that
// individual module overrides start from.
Column {
    id: page

    property var panel

    width: parent ? parent.width : 0
    spacing: 14

    SettingsCatalogRows {
        width: page.width
        settings: page.panel ? page.panel.settings : null
        panel: page.panel
        pageId: "bar"
        groups: ["Bar behaviour"]
    }

    // Layout composer -----------------------------------------------------
    Rectangle {
        width: page.width
        implicitHeight: layoutColumn.implicitHeight
        radius: 12
        color: Theme.alpha(Theme.surfaceContainer, 0.62)
        border.width: 1
        border.color: Theme.alpha(Theme.onSurface, 0.055)

        Column {
            id: layoutColumn
            width: parent.width
            spacing: 12

            Item {
                width: parent.width
                height: 40

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 7
                    text: "\uf00a"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(11)
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 34
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 7
                    text: "LAYOUT"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.uiHeading
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.2
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 7
                    text: "gear = per-widget overrides"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.uiHint
                }
            }

            LayoutEditor {
                x: 14
                width: parent.width - 28
                settings: page.panel.settings
                panel: page.panel
                onOptionsOpened: function (row) {
                    if (page.panel)
                        page.panel.revealItem(row);
                }
            }

            Item { width: 1; height: 12 }
        }
    }

    SettingsCatalogRows {
        width: page.width
        settings: page.panel ? page.panel.settings : null
        panel: page.panel
        pageId: "bar"
        groups: ["Widget defaults"]
    }

    SettingsCatalogRows {
        width: page.width
        settings: page.panel ? page.panel.settings : null
        panel: page.panel
        pageId: "bar"
        groups: ["Desktop visualizer"]
    }

    Text {
        width: page.width
        text: "Widget defaults apply to modules that have no override. Open a "
              + "module's gear in the layout editor to set it for that instance only."
        color: Theme.outlineVariant
        wrapMode: Text.Wrap
        font.family: Theme.fontFamily
        font.pixelSize: Theme.uiHint
        lineHeight: 1.35
        leftPadding: 2
        rightPadding: 2
    }

    CustomModulesEditor {
        width: page.width
        settings: page.panel.settings
    }
}
