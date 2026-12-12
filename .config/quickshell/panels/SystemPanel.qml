import QtQuick
import "../core"
import "../components"

Item {
    id: root

    property var stats: null

    implicitWidth: 356
    implicitHeight: content.implicitHeight + Theme.panelPadding * 2

    PanelBackground {
        anchors.fill: parent
    }

    component StatLine: Column {
        id: line
        property string label: ""
        property string value: ""
        property real fraction: 0
        property string detail: ""
        width: parent ? parent.width : 0
        spacing: 5

        Item {
            width: parent.width
            height: 14

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: line.label.toUpperCase()
                color: Theme.onSurfaceVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: line.value
                color: Theme.onSurface
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.weight: Font.Medium
            }
        }

        Rectangle {
            width: parent.width
            height: 5
            radius: 2.5
            color: Theme.alpha(Theme.onSurface, 0.08)

            Rectangle {
                width: Math.max(0, Math.min(1, line.fraction)) * parent.width
                height: parent.height
                radius: parent.radius
                color: line.fraction >= 0.9 ? Theme.error
                       : line.fraction >= 0.7 ? Theme.warning
                       : Theme.primary

                Behavior on width {
                    NumberAnimation {
                        duration: Theme.animNormal
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }

        Text {
            width: parent.width
            visible: line.detail !== ""
            text: line.detail
            color: Theme.outlineVariant
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }

    Column {
        id: content
        anchors.top: parent.top
        anchors.topMargin: Theme.panelPadding
        anchors.left: parent.left
        anchors.leftMargin: Theme.panelPadding
        width: parent.width - Theme.panelPadding * 2
        spacing: 13

        PanelHeader {
            width: parent.width
            title: "System"
            meta: root.stats ? "live" : ""
        }

        StatLine {
            label: "Processor"
            value: root.stats ? Math.round(root.stats.cpuPercent) + "%" : "—"
            fraction: root.stats ? root.stats.cpuPercent / 100 : 0
        }

        StatLine {
            label: "Memory"
            value: root.stats ? Math.round(root.stats.memPercent) + "%" : "—"
            fraction: root.stats ? root.stats.memPercent / 100 : 0
            detail: root.stats && root.stats.memTotalKb > 0
                    ? root.stats.formatBytes(root.stats.memUsedKb * 1024)
                      + " of " + root.stats.formatBytes(root.stats.memTotalKb * 1024)
                    : ""
        }

        StatLine {
            label: "Disk /"
            value: root.stats ? Math.round(root.stats.diskPercent) + "%" : "—"
            fraction: root.stats ? root.stats.diskPercent / 100 : 0
            detail: root.stats && root.stats.diskTotalBytes > 0
                    ? root.stats.formatBytes(root.stats.diskUsedBytes)
                      + " of " + root.stats.formatBytes(root.stats.diskTotalBytes)
                    : ""
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.08)
        }

        Item {
            width: parent.width
            height: 18

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "NETWORK"
                color: Theme.onSurfaceVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8
            }
        }

        Row {
            width: parent.width
            spacing: 8

            Rectangle {
                width: (parent.width - 8) / 2
                height: 42
                radius: Theme.tileRadius
                color: Theme.alpha(Theme.onSurface, 0.035)
                border.width: 1
                border.color: Theme.alpha(Theme.onSurface, 0.06)

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\uf063"
                    color: Theme.success
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(12)
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 28
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.stats ? root.stats.formatRate(root.stats.rxRate) : "—"
                    color: Theme.onSurface
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                }
            }

            Rectangle {
                width: (parent.width - 8) / 2
                height: 42
                radius: Theme.tileRadius
                color: Theme.alpha(Theme.onSurface, 0.035)
                border.width: 1
                border.color: Theme.alpha(Theme.onSurface, 0.06)

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\uf062"
                    color: Theme.secondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(12)
                }

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 28
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.stats ? root.stats.formatRate(root.stats.txRate) : "—"
                    color: Theme.onSurface
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                }
            }
        }
    }
}
