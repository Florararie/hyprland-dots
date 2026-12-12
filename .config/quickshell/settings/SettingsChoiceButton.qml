import QtQuick
import "../core"
import "../bar"

BarButton {
    property bool selected: false
    active: selected
    accent: Theme.primary
    labelSize: Theme.uiBody
    horizontalPadding: 11
}
