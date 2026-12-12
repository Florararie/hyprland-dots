import QtQuick
import "../core/ColorMath.js" as ColorMath
import "../core"

// WCAG contrast checks for the text pairs the shell actually uses. Ratios
// update live while the palette picker previews a colour.
Column {
    id: root

    width: parent ? parent.width : 0
    spacing: 2

    readonly property var pairs: [
        { "label": "Body text", "fg": "onBackground", "bg": "background" },
        { "label": "Surface text", "fg": "onSurface", "bg": "surface" },
        { "label": "Muted text", "fg": "onSurfaceVariant", "bg": "surface" },
        { "label": "Primary text", "fg": "primary", "bg": "background" },
        { "label": "Error text", "fg": "error", "bg": "background" },
        { "label": "On primary", "fg": "onPrimary", "bg": "primary" }
    ]

    readonly property var rows: {
        var out = [];
        for (var i = 0; i < pairs.length; i++) {
            var fg = String(Theme[pairs[i].fg]);
            var bg = String(Theme[pairs[i].bg]);
            var ratio = ColorMath.contrastRatio(fg, bg);
            out.push({
                "label": pairs[i].label,
                "ratio": ratio,
                "ratioText": ratio.toFixed(2) + ":1",
                "aa": ratio >= 4.5,
                "aaa": ratio >= 7
            });
        }
        return out;
    }

    readonly property int belowAA: {
        var count = 0;
        for (var i = 0; i < rows.length; i++) {
            if (!rows[i].aa)
                count++;
        }
        return count;
    }

    SettingsSectionTitle {
        title: belowAA === 0
               ? "CONTRAST · WCAG AA PASS"
               : "CONTRAST · " + belowAA + " BELOW AA"
    }

    Item { width: 1; height: 8 }

    Rectangle {
        width: root.width
        height: rowsColumn.implicitHeight + 28
        radius: 10
        color: Theme.alpha(Theme.surfaceContainer, 0.55)
        border.width: 1
        border.color: Theme.alpha(Theme.onSurface, 0.07)

        Column {
            id: rowsColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            Repeater {
                model: root.rows

                delegate: Item {
                    required property var modelData

                    width: rowsColumn.width
                    height: 16

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.label
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.aaa ? "AAA"
                              : modelData.aa ? "AA" : "Low"
                        color: modelData.aaa ? Theme.success
                               : modelData.aa ? Theme.secondary
                               : Theme.warning
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 34
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.ratioText
                        color: Theme.onSurfaceVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }
                }
            }
        }
    }

    Text {
        width: parent.width
        text: "AA needs 4.5:1 for body text and 3:1 for large text. "
              + "Muted labels are checked at AA anyway."
        color: Theme.outlineVariant
        wrapMode: Text.Wrap
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
        lineHeight: 1.3
        topPadding: 8
    }

    SettingsDivider { }
}
