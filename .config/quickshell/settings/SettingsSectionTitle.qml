import QtQuick
import "../core"

Text {
        property string title: ""
        height: 26
        verticalAlignment: Text.AlignBottom
        text: title
        color: Theme.primary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
        font.weight: Font.DemiBold
        font.letterSpacing: 1.2
    }
