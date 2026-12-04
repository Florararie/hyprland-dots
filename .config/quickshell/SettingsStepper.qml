import QtQuick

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
        labelSize: Theme.fontMd
        horizontalPadding: 6
        onClicked: stepper.moved(Math.max(stepper.minimum,
                                          stepper.value - stepper.step))
    }

    Text {
        anchors.verticalCenter: parent.verticalCenter
        width: 54
        horizontalAlignment: Text.AlignHCenter
        text: stepper.value + stepper.suffix
        color: Theme.onSurface
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSm
        font.weight: Font.Medium
    }

    BarButton {
        anchors.verticalCenter: parent.verticalCenter
        label: "+"
        labelSize: Theme.fontMd
        horizontalPadding: 6
        onClicked: stepper.moved(Math.min(stepper.maximum,
                                          stepper.value + stepper.step))
    }
}
