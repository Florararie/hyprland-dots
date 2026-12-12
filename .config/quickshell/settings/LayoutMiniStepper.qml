import QtQuick
import "../core"
import "../bar"

// Compact labelled stepper used by the layout editor rows and options.
Row {
    id: mini

    property string caption: "gap"
    property int value: 0
    property int minimum: 0
    property int maximum: 60
    property int step: 4

    signal moved(int value)

    spacing: 1

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: mini.caption
        color: Theme.outlineVariant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
    }

    BarButton {
        anchors.verticalCenter: parent.verticalCenter
        label: "−"
        horizontalPadding: 4
        labelSize: Theme.fontXs
        dimmed: mini.value <= mini.minimum
        onClicked: mini.moved(Math.max(mini.minimum, mini.value - mini.step))
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: 18
        horizontalAlignment: Text.AlignHCenter
        text: mini.value
        color: Theme.onSurfaceVariant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
    }

    BarButton {
        anchors.verticalCenter: parent.verticalCenter
        label: "+"
        horizontalPadding: 4
        labelSize: Theme.fontXs
        dimmed: mini.value >= mini.maximum
        onClicked: mini.moved(Math.min(mini.maximum, mini.value + mini.step))
    }
}
