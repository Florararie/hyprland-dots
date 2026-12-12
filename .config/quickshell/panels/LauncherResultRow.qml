import QtQuick
import "../core"

// One launcher result: icon, title, subtitle and the Enter hint.
Item {
    id: resultRow

    property var entry: null
    property int index: 0
    property bool selected: false
    property string iconSource: ""

    signal activated(int index, var entry)

Rectangle {
    anchors.fill: parent
    radius: 10
    color: resultRow.selected
           ? Theme.alpha(Theme.primary, 0.14)
           : resultTouch.containsMouse
             ? Theme.alpha(Theme.onSurface, 0.05)
             : "transparent"

    Behavior on color {
        ColorAnimation { duration: Theme.animFast }
    }
}

Image {
    id: resultIcon
    anchors.left: parent.left
    anchors.leftMargin: 12
    anchors.verticalCenter: parent.verticalCenter
    width: 24
    height: 24
    sourceSize.width: 24
    sourceSize.height: 24
    fillMode: Image.PreserveAspectFit
    source: resultRow.entry.calc === true || resultRow.entry.settingsLink === true
            ? "" : resultRow.iconSource
}

Text {
    // Center the fallback glyph in the icon slot instead of
    // hugging the row's left margin.
    anchors.horizontalCenter: resultIcon.horizontalCenter
    anchors.verticalCenter: resultIcon.verticalCenter
    visible: resultIcon.status !== Image.Ready
    text: resultRow.entry.settingsLink === true
          ? "\uf013"
          : resultRow.entry.calc === true ? "\uf1ec" : "\uf15b"
    color: Theme.outlineVariant
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize(16)
}

Column {
    anchors.left: parent.left
    anchors.leftMargin: 48
    anchors.right: resultHint.left
    anchors.rightMargin: 12
    anchors.verticalCenter: parent.verticalCenter
    spacing: 1

    Text {
        width: parent.width
        text: resultRow.entry.name
        color: Theme.onSurface
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontMd
        font.weight: Font.Medium
    }

    Text {
        width: parent.width
        visible: resultRow.entry.calc === true
                 || resultRow.entry.settingsLink === true
                 || resultRow.entry.genericName !== ""
                 || resultRow.entry.comment !== ""
        text: resultRow.entry.calc === true
              ? resultRow.entry.expression + "  ·  copied on Enter"
              : (resultRow.entry.genericName !== ""
                 ? resultRow.entry.genericName
                 : resultRow.entry.comment)
        color: Theme.outlineVariant
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
    }
}

Text {
    id: resultHint
    anchors.right: parent.right
    anchors.rightMargin: 14
    anchors.verticalCenter: parent.verticalCenter
    visible: resultRow.selected
    text: "↵"
    color: Theme.primary
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize(11)
}

// Hover only tints the row: moving the pointer over the
// list must never steal the keyboard selection. A click
// both selects and launches the row.
MouseArea {
    id: resultTouch
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: resultRow.activated(resultRow.index, resultRow.entry)
}
}
