import QtQuick
import "../core"

// VPN and saved Wi-Fi priority lists, driven by NetworkProfiles.
Column {
    id: root

    property NetworkProfiles controller: null

    width: parent ? parent.width : 0
    spacing: 9

    Text {
        visible: root.controller && root.controller.notice !== ""
        width: parent.width
        text: root.controller ? root.controller.notice : ""
        color: root.controller && root.controller.noticeIsError
               ? Theme.error : Theme.success
        wrapMode: Text.WordWrap
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSm
    }

    // VPN profiles ------------------------------------------------------
    Item {
        width: parent.width
        height: 16

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "VPN"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            font.weight: Font.DemiBold
            font.letterSpacing: 1
        }
    }

    Text {
        visible: root.controller && root.controller.profilesLoaded
                 && root.controller.vpnProfiles.length === 0
        width: parent.width
        text: "No VPN profiles. Add one in NetworkManager settings."
        color: Theme.outlineVariant
        wrapMode: Text.WordWrap
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSm
    }

    Repeater {
        model: root.controller ? root.controller.vpnProfiles : []

        delegate: NetworkVpnRow {
            required property var modelData

            width: root.width
            name: modelData.name
            meta: modelData.active
                  ? "Connected"
                  : (modelData.type === "wireguard"
                     ? "WireGuard profile" : "VPN profile")
            active: modelData.active
            busy: root.controller.busy === modelData.name
            onToggle: root.controller.toggleVpn(modelData)
        }
    }

    // Saved Wi-Fi priority ----------------------------------------------
    Item {
        width: parent.width
        height: 16

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "SAVED NETWORKS"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            font.weight: Font.DemiBold
            font.letterSpacing: 1
        }
    }

    Text {
        visible: root.controller && root.controller.profilesLoaded
                 && root.controller.wifiProfiles.length === 0
        width: parent.width
        text: "No saved Wi-Fi profiles"
        color: Theme.outlineVariant
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSm
    }

    Repeater {
        model: root.controller ? root.controller.wifiProfiles : []

        delegate: NetworkSavedRow {
            required property var modelData
            required property int index

            width: root.width
            name: modelData.name
            meta: modelData.active ? "Current connection" : "Saved Wi-Fi"
            active: modelData.active
            priority: modelData.priority
            canMoveUp: index > 0
            canMoveDown: root.controller
                         && index < root.controller.wifiProfiles.length - 1
            busy: root.controller.busy === modelData.name
            onMoveUp: root.controller.moveSavedProfile(modelData.name, -1)
            onMoveDown: root.controller.moveSavedProfile(modelData.name, 1)
        }
    }
}
