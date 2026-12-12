import QtQuick
import Quickshell
import Quickshell.Widgets
import "../core"

Item {
    width: parent ? parent.width : 0
    height: 54

    ClippingRectangle {
        id: avatar
        width: 52
        height: 52
        radius: 14
        color: Theme.alpha(Theme.secondary, 0.22)
        border.width: 1
        border.color: Theme.alpha(Theme.primary, 0.35)

        Image {
            id: avatarImage
            readonly property string faceSource: "file://"
                    + Quickshell.env("HOME") + "/.face"
            readonly property string configSource: "file://"
                    + Quickshell.env("HOME")
                    + "/.config/hypr/images/profile.png"
            property string chosenSource: faceSource
            anchors.fill: parent
            source: chosenSource
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 104
            sourceSize.height: 104
            asynchronous: true
            // The face file can change while the shell is running.
            cache: false

            // Fall back from ~/.face to the old profile.png and, if
            // neither loads, the glyph below stays visible.
            onStatusChanged: {
                if (status === Image.Error && chosenSource === faceSource)
                    chosenSource = configSource;
            }
        }

        Text {
            anchors.centerIn: parent
            visible: avatarImage.status !== Image.Ready
            text: "\uf007"
            color: Theme.secondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(20)
        }
    }

    Column {
        anchors.left: avatar.right
        anchors.leftMargin: 14
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Text {
            width: parent.width
            text: Quickshell.env("USER") ? Quickshell.env("USER") : "user"
            color: Theme.onSurface
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(15)
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            text: (Quickshell.env("HOSTNAME") ? Quickshell.env("HOSTNAME") : "CachyOS")
                  + " · Hyprland"
            color: Theme.outlineVariant
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
        }
    }
}
