import QtQuick
import "../core"

// Floating option list for SettingsSelect, drawn above the settings card.
Item {
    id: selectOverlay

    property var panelRef: null
    anchors.fill: parent
    visible: panelRef.selectItem !== null
    z: 30

    MouseArea {
        anchors.fill: parent
        onClicked: panelRef.closeSelect()
    }

    Rectangle {
        x: panelRef.selectX
        y: panelRef.selectY
        width: panelRef.selectWidth
        height: panelRef.selectHeight
        radius: 8
        color: Theme.alpha(Theme.surfaceContainer, 0.99)
        border.width: 1
        border.color: Theme.alpha(Theme.primary, 0.3)

        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        ListView {
            anchors.fill: parent
            anchors.margins: 5
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: panelRef.selectOptions

            delegate: Rectangle {
                id: row
                required property var modelData

                readonly property string rowValue: typeof modelData === "string"
                                                  ? modelData
                                                  : String(modelData.value)
                readonly property string rowLabel: typeof modelData === "string"
                                                   ? modelData
                                                   : String(modelData.label)
                readonly property bool current: panelRef.selectItem !== null
                                                && String(panelRef.selectItem.value)
                                                   === rowValue

                width: ListView.view.width
                height: 28
                radius: 6
                color: rowTouch.containsMouse || current
                       ? Theme.alpha(Theme.primary, current ? 0.16 : 0.07)
                       : "transparent"

                Text {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    verticalAlignment: Text.AlignVCenter
                    text: row.rowLabel
                    color: row.current ? Theme.primary : Theme.onSurface
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.uiBody
                }

                MouseArea {
                    id: rowTouch
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: panelRef.chooseSelect(row.rowValue)
                }
            }
        }
    }
}
