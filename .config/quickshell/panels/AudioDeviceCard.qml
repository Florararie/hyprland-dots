import QtQuick
import "../core"
import "../components"

Item {
    id: root

    property string label: "Output"
    property string icon: "\uf028"
    property color accent: Theme.primary
    property var node: null
    property var audio: null
    property var devices: []
    property var current: null
    property bool expanded: false

    signal toggleRequested()
    signal deviceSelected(var device)

    implicitHeight: card.implicitHeight

    Rectangle {
        id: card
        width: parent.width
        implicitHeight: body.implicitHeight + 22
        radius: 12
        color: Theme.alpha(Theme.onSurface, 0.035)
        border.width: 1
        border.color: root.expanded
                      ? Theme.alpha(root.accent, 0.28)
                      : Theme.alpha(Theme.onSurface, 0.07)

        Column {
            id: body
            anchors.top: parent.top
            anchors.topMargin: 11
            anchors.left: parent.left
            anchors.leftMargin: 12
            width: parent.width - 24
            spacing: 8

            Item {
                width: parent.width
                height: 24

                Text {
                    id: iconText
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.icon
                    color: root.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(15)
                }

                Column {
                    anchors.left: iconText.right
                    anchors.leftMargin: 9
                    anchors.right: chevron.left
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0

                    Text {
                        width: parent.width
                        text: root.node
                              ? (root.node.description || root.node.nickname || root.label)
                              : "No " + root.label.toLowerCase() + " device"
                        color: Theme.onSurface
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontMd
                        font.weight: Font.Medium
                    }

                    Text {
                        width: parent.width
                        text: root.label
                              + (root.devices.length > 1 ? " · " + root.devices.length + " devices" : "")
                        color: Theme.outlineVariant
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }
                }

                Text {
                    id: chevron
                    width: 10
                    horizontalAlignment: Text.AlignHCenter
                    anchors.right: percentText.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.expanded ? "\uf106" : "\uf107"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(9)
                    rotation: 0
                }

                Text {
                    id: percentText
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.audio ? Math.round(root.audio.volume * 100) + "%" : "—"
                    color: root.audio && root.audio.muted ? Theme.outlineVariant : Theme.onSurfaceVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.weight: Font.Medium
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleRequested()
                }
            }

            Slider {
                width: parent.width
                trackHeight: 3
                knobSize: 10
                fillColor: root.accent
                value: root.audio ? root.audio.volume : 0
                to: 1.0
                interactive: root.audio !== null
                onMoved: function (value) {
                    if (root.audio)
                        root.audio.volume = value;
                }
            }

            Column {
                width: parent.width
                spacing: 3
                visible: root.expanded

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Theme.alpha(Theme.onSurface, 0.07)
                }

                Repeater {
                    model: root.devices

                    delegate: Rectangle {
                        id: deviceRow
                        required property var modelData

                        readonly property bool current: deviceRow.modelData === root.current

                        width: body.width
                        height: 30
                        radius: 7
                        color: deviceTouch.containsMouse
                               ? Theme.alpha(Theme.onSurface, 0.05)
                               : "transparent"

                        Rectangle {
                            anchors.left: parent.left
                            anchors.leftMargin: 2
                            anchors.verticalCenter: parent.verticalCenter
                            width: 7
                            height: 7
                            radius: 2
                            color: deviceRow.current ? root.accent : "transparent"
                            border.width: 1
                            border.color: deviceRow.current
                                          ? root.accent
                                          : Theme.alpha(Theme.onSurface, 0.25)
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 18
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: deviceRow.modelData.description
                                  || deviceRow.modelData.nickname
                                  || deviceRow.modelData.name
                            color: deviceRow.current ? root.accent : Theme.onSurfaceVariant
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSm
                            font.weight: deviceRow.current ? Font.DemiBold : Font.Normal
                        }

                        MouseArea {
                            id: deviceTouch
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.deviceSelected(deviceRow.modelData)
                        }
                    }
                }
            }
        }
    }
}
