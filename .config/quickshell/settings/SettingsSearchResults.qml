import QtQuick
import "../core/SettingsCatalog.js" as Catalog
import "../core"

// Flat search across every visible catalog entry. Results keep their page and
// section context, so a match still tells you where the setting lives.
Column {
    id: root

    property var settings: null
    property var panel: null
    property string query: ""

    width: parent ? parent.width : 0
    spacing: 12

    readonly property var results: Catalog.searchEntries(root.query, root.settings)

    Item {
        width: parent.width
        height: 46

        Text {
            anchors.left: parent.left
            anchors.top: parent.top
            text: root.results.length === 1
                  ? "1 matching setting"
                  : root.results.length + " matching settings"
            color: Theme.onSurface
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(16)
            font.weight: Font.DemiBold
        }

        Text {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            text: "Press Escape to clear the search"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.uiHint
        }
    }

    Rectangle {
        width: parent.width
        height: resultsColumn.implicitHeight
        visible: root.results.length > 0
        radius: 12
        color: Theme.alpha(Theme.surfaceContainer, 0.62)
        border.width: 1
        border.color: Theme.alpha(Theme.onSurface, 0.055)

        Column {
            id: resultsColumn
            width: parent.width

            Repeater {
                model: root.results

                delegate: Column {
                    id: resultRow
                    required property var modelData
                    required property int index

                    readonly property var meta: Catalog.page(resultRow.modelData.page)
                    readonly property var previous: index > 0
                                                        ? root.results[index - 1]
                                                        : null
                    readonly property bool startsSection: !previous
                                                        || previous.page
                                                           !== modelData.page
                                                        || previous.group
                                                           !== modelData.group

                    width: resultsColumn.width

                    Item {
                        width: parent.width
                        height: resultRow.startsSection ? 40 : 4

                        Text {
                            visible: resultRow.startsSection
                            anchors.left: parent.left
                            anchors.leftMargin: 14
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 7
                            text: (resultRow.meta ? resultRow.meta.label : "Settings").toUpperCase()
                                  + "  ·  " + resultRow.modelData.group.toUpperCase()
                            color: Theme.primary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.uiHeading
                            font.weight: Font.DemiBold
                            font.letterSpacing: 1.1
                        }
                    }

                    SettingsCatalogRow {
                        width: parent.width
                        settings: root.settings
                        panel: root.panel
                        entry: resultRow.modelData
                    }

                    Rectangle {
                        x: 14
                        width: parent.width - 28
                        height: 1
                        visible: resultRow.index < root.results.length - 1
                        color: Theme.alpha(Theme.onSurface, 0.055)
                    }
                }
            }

            Item { width: 1; height: 6 }
        }
    }

    Text {
        visible: root.results.length === 0
        width: parent.width
        text: "No setting matches \u201c" + root.query + "\u201d"
        color: Theme.outlineVariant
        wrapMode: Text.Wrap
        font.family: Theme.fontFamily
        font.pixelSize: Theme.uiBody
        topPadding: 6
    }
}
