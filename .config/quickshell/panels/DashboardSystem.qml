import QtQuick
import Quickshell
import "../core"

Rectangle {
    id: card

    property var stats: null

    signal openRequested()

    width: parent ? parent.width : 0
    height: 124
    radius: 11
    visible: card.stats !== null
    color: statsTouch.containsMouse
           ? Theme.alpha(Theme.secondary, 0.055)
           : Theme.alpha(Theme.onSurface, 0.03)
    border.width: 1
    border.color: Theme.alpha(Theme.onSurface, 0.06)

    Column {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 8

        Item {
            width: parent.width
            height: 13

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "SYSTEM"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: card.stats && card.stats.sampled
                      ? "\uf063 " + card.shortRate(card.stats.rxRate)
                        + "  \uf062 " + card.shortRate(card.stats.txRate)
                      : ""
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }
        }

        Repeater {
            model: 3

            delegate: Column {
                id: mini
                required property int index
                width: parent.width
                spacing: 4

                Item {
                    width: parent.width
                    height: 13

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: card.statLabel(mini.index)
                        color: Theme.onSurfaceVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: card.statValue(mini.index)
                        color: Theme.onSurface
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                        font.weight: Font.Medium
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 4
                    radius: 2
                    color: Theme.alpha(Theme.onSurface, 0.08)

                    Rectangle {
                        width: Math.max(0, Math.min(1, card.statFraction(mini.index)))
                               * parent.width
                        height: parent.height
                        radius: parent.radius
                        color: card.statFraction(mini.index) >= 0.9 ? Theme.error
                               : card.statFraction(mini.index) >= 0.7 ? Theme.warning
                               : Theme.primary

                        Behavior on width {
                            NumberAnimation {
                                duration: Theme.animNormal
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }
            }
        }
    }

    MouseArea {
        id: statsTouch
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.openRequested()
    }
    function shortRate(value) {
        var number = Number(value);
        if (!isFinite(number) || number < 1)
            return "0";
        if (number < 1024)
            return number.toFixed(0) + "B";
        if (number < 1024 * 1024)
            return (number / 1024).toFixed(0) + "K";
        if (number < 1024 * 1024 * 1024)
            return (number / (1024 * 1024)).toFixed(1) + "M";
        return (number / (1024 * 1024 * 1024)).toFixed(1) + "G";
    }

    function statLabel(index) {
        return index === 0 ? "CPU" : index === 1 ? "MEMORY" : "DISK";
    }

    function statValue(index) {
        if (!card.stats)
            return "—";
        if (index === 0)
            return Math.round(card.stats.cpuPercent) + "%";
        if (index === 1)
            return card.stats.formatBytes(card.stats.memUsedKb * 1024)
                   + " / " + card.stats.formatBytes(card.stats.memTotalKb * 1024);
        return card.stats.diskTotalBytes > 0
               ? Math.round(card.stats.diskPercent) + "%  ·  "
                 + card.stats.formatBytes(card.stats.diskUsedBytes)
               : "—";
    }

    function statFraction(index) {
        if (!card.stats)
            return 0;
        if (index === 0)
            return card.stats.cpuPercent / 100;
        if (index === 1)
            return card.stats.memPercent / 100;
        return card.stats.diskPercent / 100;
    }

}
