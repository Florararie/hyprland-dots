import QtQuick
import "../core"

// The Wi-Fi connection summary shown at the top of the network panel.
Rectangle {
    id: card

    property string name: ""
    property string detailText: ""
    property string glyph: "\uf1eb"
    property bool pending: false
    property bool known: false
    property bool detailsAvailable: false
    property bool visibleCard: false

    signal toggleDetails()
    signal cancelPending()
    signal disconnectRequested()
    signal forgetRequested()

    visible: card.visibleCard
    width: parent ? parent.width : 0
    height: 58
    radius: 10
    color: touch.containsMouse
           ? Theme.alpha(Theme.onSurface, 0.06)
           : Theme.alpha(Theme.surfaceContainer, 0.65)
    border.width: 1
    border.color: card.pending
                  ? Theme.alpha(Theme.warning, 0.35)
                  : Theme.alpha(Theme.primary, 0.22)

    Text {
        id: wifiIcon
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: card.glyph
        color: Theme.primary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize(17)
    }

    Column {
        anchors.left: wifiIcon.right
        anchors.leftMargin: 10
        anchors.right: wifiActions.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Text {
            width: parent.width
            text: card.name
            color: Theme.onSurface
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            text: card.pending ? "Connecting…" : card.detailText
            color: card.pending ? Theme.warning : Theme.outlineVariant
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        visible: !touch.containsMouse && !card.pending
        text: "Connected"
        color: Theme.success
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontXs
    }

    Row {
        id: wifiActions
        z: 2
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12
        visible: card.pending || touch.containsMouse

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: card.pending ? "Cancel" : "Disconnect"
            color: card.pending ? Theme.warning : Theme.secondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs

            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (card.pending)
                        card.cancelPending();
                    else
                        card.disconnectRequested();
                }
            }
        }

        Text {
            visible: !card.pending && card.known
            anchors.verticalCenter: parent.verticalCenter
            text: "Forget"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs

            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                onClicked: card.forgetRequested()
            }
        }
    }

    MouseArea {
        id: touch
        anchors.fill: parent
        hoverEnabled: true
        onClicked: {
            if (card.detailsAvailable && !card.pending)
                card.toggleDetails();
        }
    }
}
