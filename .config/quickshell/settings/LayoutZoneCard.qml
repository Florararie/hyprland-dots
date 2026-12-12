import QtQuick
import "../bar/BarLayout.js" as BarLayout
import "../core"

// One zone (left/center/right) of the layout editor: its module list, the
// add-module catalogue and the saved/custom module chips.
Rectangle {
    id: zoneCard

    required property var editor
    required property string zone

    readonly property var entries: editor.layout[zone] || []
    readonly property bool adding: zone === "left" ? editor.addingLeft
                                   : zone === "center" ? editor.addingCenter
                                                       : editor.addingRight

    width: parent ? parent.width : 0
    height: zoneColumn.implicitHeight + 20
    radius: 12
    readonly property bool dragHighlighted: editor.dragging
                                          && (editor.dragZone === zone
                                              || editor.dragOverZone === zone)
    color: dragHighlighted
           ? Theme.alpha(Theme.primary, 0.045)
           : Theme.alpha(Theme.onSurface, 0.025)
    border.width: 1
    border.color: dragHighlighted
                  ? Theme.alpha(Theme.primary, 0.38)
                  : Theme.alpha(Theme.onSurface, 0.07)

    Component.onCompleted: editor.registerZone(zone, zoneCard)

    function containsScene(x, y) {
        var origin = zoneCard.mapToItem(null, 0, 0);
        return x >= origin.x && x <= origin.x + zoneCard.width
            && y >= origin.y && y <= origin.y + zoneCard.height;
    }

    Behavior on color { ColorAnimation { duration: Theme.animFast } }
    Behavior on border.color { ColorAnimation { duration: Theme.animFast } }

    Column {
        id: zoneColumn
        x: 10
        y: 10
        width: parent.width - 20
        spacing: 6

        Item {
            width: parent.width
            height: 24

            Text {
                id: zoneTitle
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: editor.zoneLabel(zoneCard.zone).toUpperCase()
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }

            Text {
                anchors.left: zoneTitle.right
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: zoneCard.entries.length
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }

            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: addLabel.implicitWidth + 18
                height: 22
                radius: 6
                color: addTouch.containsMouse
                       ? Theme.alpha(Theme.secondary, 0.18)
                       : Theme.alpha(Theme.secondary, 0.08)

                Text {
                    id: addLabel
                    anchors.centerIn: parent
                    text: zoneCard.adding ? "Close" : "+ Add"
                    color: Theme.secondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    font.weight: Font.Medium
                }

                MouseArea {
                    id: addTouch
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    onClicked: {
                        if (zoneCard.zone === "left")
                            editor.addingLeft = !editor.addingLeft;
                        else if (zoneCard.zone === "center")
                            editor.addingCenter = !editor.addingCenter;
                        else
                            editor.addingRight = !editor.addingRight;
                    }
                }
            }
        }

        Text {
            width: parent.width
            visible: zoneCard.entries.length === 0
            text: "Empty — add a module below."
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }

        Repeater {
            model: zoneCard.entries

            delegate: LayoutModuleRow {
                required property var modelData

                editor: zoneCard.editor
                zone: zoneCard.zone
                entry: modelData
            }
        }

        Flow {
            width: parent.width
            spacing: 5
            visible: zoneCard.adding

            Repeater {
                model: BarLayout.catalog

                delegate: Rectangle {
                    id: addChip
                    required property var modelData

                    implicitWidth: chipText.implicitWidth + 16
                    height: 26
                    radius: 7
                    color: chipTouch.containsMouse
                           ? Theme.alpha(Theme.primary, 0.16)
                           : Theme.alpha(Theme.onSurface, 0.04)
                    border.width: 1
                    border.color: Theme.alpha(Theme.onSurface, 0.07)

                    Text {
                        id: chipText
                        anchors.centerIn: parent
                        text: addChip.modelData.label
                        color: chipTouch.containsMouse ? Theme.primary : Theme.onSurfaceVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }

                    MouseArea {
                        id: chipTouch
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: editor.addType(zoneCard.zone,
                                                  addChip.modelData.type)
                    }
                }
            }

            Text {
                height: 26
                visible: editor.settings.widgets.length > 0
                text: "SAVED"
                color: Theme.outlineVariant
                verticalAlignment: Text.AlignVCenter
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(9)
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }

            Text {
                height: 26
                visible: editor.settings.customModules.length > 0
                text: "CUSTOM"
                color: Theme.outlineVariant
                verticalAlignment: Text.AlignVCenter
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(9)
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }

            Repeater {
                model: editor.settings.customModules

                delegate: Rectangle {
                    id: customChip
                    required property var modelData

                    implicitWidth: customChipText.implicitWidth + 18
                    height: 26
                    radius: 7
                    color: customChipTouch.containsMouse
                           ? Theme.alpha(Theme.success, 0.18)
                           : Theme.alpha(Theme.success, 0.07)
                    border.width: 1
                    border.color: Theme.alpha(Theme.success, 0.24)

                    Text {
                        id: customChipText
                        anchors.centerIn: parent
                        text: "⌘ " + customChip.modelData.label
                        color: customChipTouch.containsMouse ? Theme.onSurface : Theme.onSurfaceVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }

                    MouseArea {
                        id: customChipTouch
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: editor.settings.addCustomInstance(
                            editor.editMonitor, zoneCard.zone,
                            customChip.modelData.id)
                    }
                }
            }

            Repeater {
                model: editor.settings.widgets

                delegate: Rectangle {
                    id: savedChip
                    required property var modelData

                    implicitWidth: savedChipText.implicitWidth + 18
                    height: 26
                    radius: 7
                    color: savedChipTouch.containsMouse
                           ? Theme.alpha(Theme.secondary, 0.2)
                           : Theme.alpha(Theme.secondary, 0.09)
                    border.width: 1
                    border.color: Theme.alpha(Theme.secondary, 0.25)

                    Text {
                        id: savedChipText
                        anchors.centerIn: parent
                        text: "★ " + savedChip.modelData.label
                        color: savedChipTouch.containsMouse ? Theme.onSurface : Theme.onSurfaceVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }

                    MouseArea {
                        id: savedChipTouch
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: editor.settings.insertWidget(
                            editor.editMonitor, zoneCard.zone,
                            savedChip.modelData.id)
                    }
                }
            }
        }
    }
}
