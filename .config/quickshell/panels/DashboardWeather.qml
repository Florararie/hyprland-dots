import QtQuick
import Quickshell
import "../core"

Rectangle {
    id: card

    property var weather: null
    property bool weatherReady: false

    signal openRequested()

    width: parent ? parent.width : 0
    // Sized from the content plus a roomier bottom inset so the
    // Today/Tomorrow row never sits on the card edge.
    height: weatherContent.implicitHeight + 28
    radius: 11
    visible: card.weather !== null && card.weather.configured
    color: weatherTouch.containsMouse
           ? Theme.alpha(Theme.tertiary, 0.07)
           : Theme.alpha(Theme.onSurface, 0.03)
    border.width: 1
    border.color: Theme.alpha(Theme.onSurface, 0.06)

    Column {
        id: weatherContent
        anchors.top: parent.top
        anchors.topMargin: 12
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.right: parent.right
        anchors.rightMargin: 12
        spacing: 4

        Item {
            width: parent.width
            height: 13

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "WEATHER"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: card.weather && card.weather.location !== ""
                      ? card.weather.location
                        + (card.weather.lastUpdated !== ""
                           ? " · " + card.weather.lastUpdated : "")
                      : card.weather ? card.weather.city : ""
                color: Theme.outlineVariant
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }
        }

        Item {
            width: parent.width
            height: 44

            Text {
                id: dashWeatherIcon
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: card.weather && card.weather.current
                      ? card.weather.iconFor(card.weather.current.kind,
                                             card.weather.current.isDay)
                      : "\ue312"
                color: Theme.tertiary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(26)
            }

            Text {
                id: dashWeatherTemp
                anchors.left: dashWeatherIcon.right
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: card.weather ? card.weather.tempText : "--"
                color: Theme.onSurface
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(22)
                font.weight: Font.DemiBold
            }

            Column {
                anchors.left: dashWeatherTemp.right
                anchors.leftMargin: 12
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Text {
                    width: parent.width
                    text: !card.weatherReady
                          ? (card.weather && card.weather.status === "loading"
                             ? "Fetching forecast…"
                             : card.weather && card.weather.status === "error"
                               ? card.weather.errorText : "No data yet")
                          : card.weather.labelFor(card.weather.current.kind)
                    color: Theme.onSurface
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontMd
                    font.weight: Font.Medium
                }

                Text {
                    width: parent.width
                    visible: card.weatherReady
                    text: card.weatherReady
                          ? "Feels like " + Math.round(card.weather.current.feels)
                            + (card.weather.units === "fahrenheit" ? "°F" : "°C")
                            + "  ·  " + Math.round(card.weather.current.humidity) + "%"
                          : ""
                    color: Theme.outlineVariant
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }
        }

        Row {
            width: parent.width
            spacing: 16
            visible: card.weatherReady

            Repeater {
                model: card.weatherReady ? card.weather.days.slice(0, 2) : []

                delegate: Text {
                    required property var modelData
                    text: modelData.label + "  " + Math.round(modelData.max)
                          + "° / " + Math.round(modelData.min) + "°"
                    color: Theme.onSurfaceVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }
        }
    }

    MouseArea {
        id: weatherTouch
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.openRequested()
    }
}
