import QtQuick

BarButton {
        property bool selected: false
        active: selected
        accent: Theme.primary
        labelSize: Theme.fontXs
        horizontalPadding: 10
    }
