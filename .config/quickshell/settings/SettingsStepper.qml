import QtQuick
import "../core"
import "../bar"

Row {
    id: stepper

    property int value: 0
    property int step: 1
    property int minimum: 0
    property int maximum: 100
    property string suffix: ""

    signal moved(int value)

    spacing: 2

    BarButton {
        anchors.verticalCenter: parent.verticalCenter
        label: "−"
        labelSize: Theme.uiBody
        horizontalPadding: 7
        onClicked: stepper.moved(Math.max(stepper.minimum,
                                          stepper.value - stepper.step))
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: 66
        horizontalAlignment: Text.AlignHCenter
        text: stepper.value + stepper.suffix
        color: Theme.onSurface
        font.family: Theme.fontFamily
        font.pixelSize: Theme.uiBody
        font.weight: Font.Medium
    }

    BarButton {
        anchors.verticalCenter: parent.verticalCenter
        label: "+"
        labelSize: Theme.uiBody
        horizontalPadding: 7
        onClicked: stepper.moved(Math.min(stepper.maximum,
                                          stepper.value + stepper.step))
    }
}
