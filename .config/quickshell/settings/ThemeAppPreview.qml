import QtQuick
import "../core"

// A small mock application window painted entirely with the live palette.
// It exists so a theme can be judged as a whole (chrome, sidebar, text,
// buttons and status colours) instead of one swatch at a time.
Item {
    id: root

    implicitHeight: 248
    width: parent ? parent.width : 0

    Rectangle {
        anchors.fill: parent
        anchors.margins: 14
        radius: 10
        color: Theme.background
        border.width: 1
        border.color: Theme.outline
        clip: true

        Column {
            anchors.fill: parent
            spacing: 0

            // Title bar.
            Rectangle {
                width: parent.width
                height: 30
                color: Theme.surfaceContainerHigh

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5

                    Repeater {
                        model: [Theme.error, Theme.warning, Theme.success]

                        delegate: Rectangle {
                            required property var modelData
                            width: 7
                            height: 7
                            radius: 3.5
                            color: modelData
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: "Notes — Flory shell"
                    color: Theme.onSurface
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(9)
                }
            }

            Row {
                width: parent.width
                height: parent.height - 30
                spacing: 0

                // Sidebar.
                Rectangle {
                    width: 150
                    height: parent.height
                    color: Theme.surfaceContainer

                    Column {
                        anchors.fill: parent
                        anchors.topMargin: 10
                        spacing: 3

                        Text {
                            x: 12
                            text: "WORKSPACE"
                            color: Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(8)
                            font.letterSpacing: 1
                        }

                        Repeater {
                            model: [
                                { "label": "Overview", "active": true },
                                { "label": "Journal", "active": false },
                                { "label": "Archive", "active": false }
                            ]

                            delegate: Rectangle {
                                required property var modelData
                                width: 138
                                height: 26
                                x: 6
                                radius: 6
                                color: modelData.active
                                       ? Theme.alpha(Theme.primary, 0.16)
                                       : "transparent"

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.leftMargin: 8
                                    text: modelData.label
                                    color: modelData.active
                                           ? Theme.primary : Theme.onSurfaceVariant
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize(9)
                                    font.weight: modelData.active
                                                 ? Font.DemiBold : Font.Normal
                                }
                            }
                        }

                        Item { width: 1; height: 8 }

                        Text {
                            x: 12
                            text: "LABELS"
                            color: Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(8)
                            font.letterSpacing: 1
                        }

                        Row {
                            x: 12
                            spacing: 5

                            Repeater {
                                model: [Theme.secondary, Theme.tertiary, Theme.success]

                                delegate: Rectangle {
                                    required property var modelData
                                    width: 8
                                    height: 8
                                    radius: 4
                                    color: modelData
                                }
                            }
                        }
                    }
                }

                // Main pane.
                Rectangle {
                    width: parent.width - 150
                    height: parent.height
                    color: Theme.surface

                    Column {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 8

                        Text {
                            text: "Project notes"
                            color: Theme.onSurface
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(13)
                            font.weight: Font.DemiBold
                        }

                        Text {
                            width: parent.width
                            text: "Body text uses the foreground colour, while "
                                  + "captions and hints step back to the muted "
                                  + "and dim variants."
                            color: Theme.onSurfaceVariant
                            wrapMode: Text.Wrap
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSize(9)
                            lineHeight: 1.35
                        }

                        Row {
                            spacing: 6

                            Repeater {
                                model: [
                                    { "label": "Success", "tone": Theme.success },
                                    { "label": "Warning", "tone": Theme.warning },
                                    { "label": "Error", "tone": Theme.error }
                                ]

                                delegate: Rectangle {
                                    required property var modelData
                                    width: chipText.implicitWidth + 16
                                    height: 20
                                    radius: 10
                                    color: Theme.alpha(modelData.tone, 0.16)
                                    border.width: 1
                                    border.color: Theme.alpha(modelData.tone, 0.4)

                                    Text {
                                        id: chipText
                                        anchors.centerIn: parent
                                        text: modelData.label
                                        color: modelData.tone
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSize(8)
                                        font.weight: Font.Medium
                                    }
                                }
                            }
                        }

                        Item { width: 1; height: 2 }

                        Row {
                            spacing: 8

                            Rectangle {
                                width: saveText.implicitWidth + 22
                                height: 26
                                radius: 7
                                color: Theme.primary

                                Text {
                                    id: saveText
                                    anchors.centerIn: parent
                                    text: "Save note"
                                    color: Theme.background
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize(9)
                                    font.weight: Font.DemiBold
                                }
                            }

                            Rectangle {
                                width: cancelText.implicitWidth + 22
                                height: 26
                                radius: 7
                                color: "transparent"
                                border.width: 1
                                border.color: Theme.outline

                                Text {
                                    id: cancelText
                                    anchors.centerIn: parent
                                    text: "Cancel"
                                    color: Theme.onSurface
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSize(9)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
