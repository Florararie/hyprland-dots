import QtQuick
import "../core"
import "../services"

// A bad hand edit should be visible instead of silently clamped. The card only
// appears when SettingsStore had to repair something on load.
Rectangle {
    id: root

    property var settings: null

    width: parent ? parent.width : 0
    height: visible ? warningColumn.implicitHeight + 20 : 0
    visible: settings !== null && settings.diagnostics.length > 0
    radius: 12
    color: Theme.alpha(Theme.warning, 0.08)
    border.width: 1
    border.color: Theme.alpha(Theme.warning, 0.28)

    Column {
        id: warningColumn
        x: 14
        y: 10
        width: parent.width - 28
        spacing: 5

        Row {
            spacing: 7

            Text {
                text: "\uf071"
                color: Theme.warning
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(11)
            }

            Text {
                text: "settings.json was repaired"
                color: Theme.warning
                font.family: Theme.fontFamily
                font.pixelSize: Theme.uiBody
                font.weight: Font.DemiBold
            }
        }

        Repeater {
            model: root.settings ? root.settings.diagnostics : []

            delegate: Text {
                width: parent.width
                text: "• " + modelData.message
                color: Theme.onSurfaceVariant
                wrapMode: Text.Wrap
                font.family: Theme.fontFamily
                font.pixelSize: Theme.uiHint
                lineHeight: 1.3
            }
        }
    }
}
