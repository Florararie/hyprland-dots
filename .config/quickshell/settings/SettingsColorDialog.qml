import QtQuick
import "../core"
import "../bar"

// Floating colour editor above a dimmed settings page.
// Colour window ------------------------------------------------------
// A separate floating surface above the settings card. The page behind it
// is dimmed; the colour previews live and is kept only when Done is
// pressed. ✕, an outside click or Escape discard the preview.
Rectangle {
    id: pickerOverlay

    property var panelRef: null

    function cancel() {
        if (colorPopup)
            colorPopup.cancel();
    }

    function commit() {
        if (colorPopup)
            colorPopup.commit();
    }
    anchors.fill: parent
    visible: panelRef.pickerKey !== ""
    color: Theme.alpha("#000000", 0.42)

    MouseArea {
        anchors.fill: parent
        onClicked: panelRef.cancelPicker()
    }

    Rectangle {
        id: pickerCard
        width: 404
        height: pickerColumn.implicitHeight + 40
        anchors.centerIn: parent
        radius: 16
        color: Theme.alpha(Theme.background, 0.995)
        border.width: 1
        border.color: Theme.alpha(Theme.primary, 0.35)

        opacity: pickerOverlay.visible ? 1 : 0
        scale: pickerOverlay.visible ? 1 : 0.96
        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.animFast
                easing.type: Easing.OutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        Column {
            id: pickerColumn
            x: 20
            y: 20
            width: parent.width - 40
            spacing: 12

            Item {
                width: parent.width
                height: 24

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: panelRef.colorLabel(panelRef.pickerKey)
                    color: Theme.onSurface
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                    font.weight: Font.DemiBold
                }

                BarButton {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    label: "✕"
                    labelSize: 11
                    horizontalPadding: 7
                    onClicked: panelRef.cancelPicker()
                }
            }

            SettingsColorPicker {
                panel: panelRef
                id: colorPopup
                width: parent.width
                colorKey: panelRef.pickerKey
                sourceColor: panelRef.pickerKey !== ""
                              ? panelRef.settings.colorValue(panelRef.pickerKey)
                              : "black"
            }

            Item {
                width: parent.width
                height: 28

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Live preview · press Done to keep"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }

                BarButton {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    label: "Done"
                    horizontalPadding: 12
                    labelSize: Theme.fontXs
                    onClicked: panelRef.applyPicker()
                }
            }
        }
    }
}
