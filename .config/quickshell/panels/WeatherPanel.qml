import QtQuick
import "../core"
import "../components"

Item {
    id: root

    property var weather: null

    implicitWidth: 360
    implicitHeight: content.implicitHeight + Theme.panelPadding * 2

    readonly property string unit: weather && weather.units === "fahrenheit" ? "°F" : "°C"

    PanelBackground {
        anchors.fill: parent
    }

    Column {
        id: content
        anchors.top: parent.top
        anchors.topMargin: Theme.panelPadding
        anchors.left: parent.left
        anchors.leftMargin: Theme.panelPadding
        width: parent.width - Theme.panelPadding * 2
        spacing: 12

        PanelHeader {
            width: parent.width
            title: "Weather"
            meta: root.weather && root.weather.location !== ""
                  ? root.weather.location + (root.weather.lastUpdated !== ""
                                             ? " · " + root.weather.lastUpdated : "")
                  : ""
        }

        Item {
            width: parent.width
            height: 54
            visible: root.weather !== null && root.weather.ready

            Text {
                id: bigIcon
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: root.weather && root.weather.current
                      ? root.weather.iconFor(root.weather.current.kind,
                                             root.weather.current.isDay)
                      : "\uf0c2"
                color: Theme.tertiary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(34)
            }

            Text {
                id: bigTemp
                anchors.left: bigIcon.right
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                text: root.weather ? root.weather.tempText : "—"
                color: Theme.onSurface
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(30)
                font.weight: Font.DemiBold
            }

            Column {
                anchors.left: bigTemp.right
                anchors.leftMargin: 12
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Text {
                    width: parent.width
                    text: root.weather && root.weather.current
                          ? root.weather.labelFor(root.weather.current.kind) : ""
                    color: Theme.onSurface
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.weight: Font.Medium
                }

                Text {
                    width: parent.width
                    visible: root.weather && root.weather.current
                    text: root.weather && root.weather.current
                          ? "Feels like " + Math.round(root.weather.current.feels)
                            + root.unit : ""
                    color: Theme.outlineVariant
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }
        }

        Row {
            width: parent.width
            spacing: 8
            visible: root.weather !== null && root.weather.ready

            Rectangle {
                width: (parent.width - 8) / 2
                height: 40
                radius: Theme.tileRadius
                color: Theme.alpha(Theme.onSurface, 0.035)
                border.width: 1
                border.color: Theme.alpha(Theme.onSurface, 0.06)

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.weather ? root.weather.humidityIcon : "\ue373"
                    color: Theme.tertiary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(11)
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 28
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.weather && root.weather.current
                          ? Math.round(root.weather.current.humidity) + "%" : "—"
                    color: Theme.onSurface
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                }
            }

            Rectangle {
                width: (parent.width - 8) / 2
                height: 40
                radius: Theme.tileRadius
                color: Theme.alpha(Theme.onSurface, 0.035)
                border.width: 1
                border.color: Theme.alpha(Theme.onSurface, 0.06)

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.weather ? root.weather.windIcon : "\ue34b"
                    color: Theme.tertiary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(11)
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 28
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.weather && root.weather.current
                          ? Math.round(root.weather.current.wind)
                            + (root.weather.units === "fahrenheit" ? " mph" : " km/h")
                          : "—"
                    color: Theme.onSurface
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.08)
            visible: root.weather !== null && root.weather.ready
        }

        Column {
            width: parent.width
            spacing: 4
            visible: root.weather !== null && root.weather.days.length > 0

            Repeater {
                model: root.weather ? root.weather.days : []

                delegate: Item {
                    id: dayRow
                    required property var modelData

                    width: parent.width
                    height: 26

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: dayRow.modelData.label
                        color: Theme.onSurfaceVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSm
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 104
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.weather.iconFor(dayRow.modelData.kind, true)
                        color: Theme.tertiary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(13)
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: Math.round(dayRow.modelData.max) + "°  "
                              + Math.round(dayRow.modelData.min) + "°"
                        color: Theme.onSurface
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSm
                    }
                }
            }
        }

        Text {
            width: parent.width
            visible: root.weather !== null && root.weather.status === "unset"
            text: "Set a city in Settings → Weather"
            color: Theme.outlineVariant
            wrapMode: Text.Wrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
        }

        Text {
            width: parent.width
            visible: root.weather !== null && root.weather.status === "error"
            text: root.weather ? root.weather.errorText : ""
            color: Theme.error
            wrapMode: Text.Wrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
        }

        Item {
            width: parent.width
            height: 12
            visible: root.weather !== null && root.weather.status === "loading"

            Text {
                anchors.left: parent.left
                text: "Fetching forecast…"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }
        }
    }
}
