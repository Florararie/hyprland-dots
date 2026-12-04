import QtQuick

Column {
    property var panel
    width: parent ? parent.width : 0
    spacing: 12

                    Item {
                        width: parent.width
                        height: layoutHeading.implicitHeight

                        Column {
                            id: layoutHeading
                            width: parent.width
                            spacing: 3

                            Text {
                                text: "Bar layout"
                                color: Theme.onSurface
                                font.family: Theme.fontFamily
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }

                            Text {
                                width: parent.width
                                text: "Place any module in any zone, repeat modules, and add "
                                      + "dividers, separators, fixed spaces or flexible spacers."
                                color: Theme.outlineVariant
                                wrapMode: Text.Wrap
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontXs
                            }
                        }
                    }

                    LayoutEditor {
                        width: parent.width
                        settings: panel.settings
                    }

                    CustomModulesEditor {
                        width: parent.width
                        settings: panel.settings
                    }
}
