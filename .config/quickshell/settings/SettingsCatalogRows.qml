import QtQuick
import "../core/SettingsCatalog.js" as Catalog
import "../core"
import "../bar"

// Renders every visible catalog entry for one page, grouped into section
// cards. Section order and membership come from SettingsCatalog.js, so a new
// setting only needs its page and group fields.
Column {
    id: root

    property var settings: null
    property var panel: null
    property string pageId: ""
    // Empty renders every section; otherwise only these section titles, in
    // the order given.
    property var groups: []

    width: parent ? parent.width : 0
    spacing: 14

    readonly property var sections: {
        var all = Catalog.sectionsForPage(root.pageId);
        if (root.groups.length === 0)
            return all;
        var out = [];
        for (var i = 0; i < root.groups.length; i++) {
            for (var j = 0; j < all.length; j++) {
                if (all[j].title === root.groups[i]) {
                    out.push(all[j]);
                    break;
                }
            }
        }
        return out;
    }

    Repeater {
        model: root.sections

        delegate: Rectangle {
            id: card
            required property var modelData
            // First click asks, second click within three seconds resets.
            property bool resetPending: false

            width: root.width
            implicitHeight: cardColumn.implicitHeight
            radius: 12
            color: Theme.alpha(Theme.surfaceContainer, 0.62)
            border.width: 1
            border.color: Theme.alpha(Theme.onSurface, 0.055)

            Timer {
                id: resetTimer
                interval: 5000
                onTriggered: card.resetPending = false
            }

            Column {
                id: cardColumn
                width: parent.width

                Item {
                    width: parent.width
                    height: 40

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: card.modelData.title.toUpperCase()
                        color: Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.uiHeading
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.2
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        visible: root.panel !== null

                        BarButton {
                            label: card.resetPending ? "Sure?" : "Reset"
                            labelSize: Theme.uiHint
                            horizontalPadding: 8
                            active: card.resetPending
                            accessibleName: "Reset " + card.modelData.title + " to defaults"
                            onClicked: {
                                if (!card.resetPending) {
                                    card.resetPending = true;
                                    resetTimer.restart();
                                    return;
                                }
                                card.resetPending = false;
                                resetTimer.stop();
                                root.panel.resetSection(card.modelData.title,
                                                        card.modelData.items);
                            }
                        }

                        BarButton {
                            label: "Export"
                            labelSize: Theme.uiHint
                            horizontalPadding: 8
                            accessibleName: "Export " + card.modelData.title + " as JSON"
                            onClicked: root.panel.exportSection(root.pageId,
                                                                card.modelData.title,
                                                                card.modelData.items)
                        }
                    }
                }

                Repeater {
                    model: card.modelData.items

                    delegate: Column {
                        id: rowHolder
                        required property var modelData
                        required property int index

                        width: cardColumn.width

                        SettingsCatalogRow {
                            width: parent.width
                            settings: root.settings
                            panel: root.panel
                            entry: rowHolder.modelData
                        }

                        Rectangle {
                            x: 14
                            width: parent.width - 28
                            height: 1
                            visible: rowHolder.index < card.modelData.items.length - 1
                            color: Theme.alpha(Theme.onSurface, 0.055)
                        }
                    }
                }

                Item { width: 1; height: 6 }
            }
        }
    }
}
