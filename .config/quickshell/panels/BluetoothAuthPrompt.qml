import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../core"

// Modal prompt for BlueZ pairing confirmations, passkey/PIN entry and
// protected-service authorization. It appears above other windows and takes
// keyboard focus only while a prompt is pending.
PanelWindow {
    id: window

    property var authRequest: null
    property var respond: function (id, accepted, value) {}
    property var dismissDisplay: function () {}

    readonly property bool showing: authRequest !== null
    readonly property string kind: authRequest ? String(authRequest.kind || "") : ""
    readonly property bool displayKind: kind.indexOf("display-") === 0
    readonly property bool inputKind: kind === "passkey" || kind === "pincode"
    readonly property string deviceText: authRequest
                                         ? String(authRequest.name || authRequest.address || "")
                                         : ""
    readonly property string code: authRequest && authRequest.code
                                   ? String(authRequest.code) : ""
    property string entered: ""

    readonly property var targetScreen: {
        var screens = Quickshell.screens;
        var focused = Hyprland.focusedMonitor;
        if (focused) {
            for (var i = 0; i < screens.length; i++) {
                if (screens[i].name === focused.name)
                    return screens[i];
            }
        }
        return screens.length > 0 ? screens[0] : null;
    }

    screen: targetScreen
    visible: showing
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-bluetooth-auth"
    WlrLayershell.keyboardFocus: showing ? WlrKeyboardFocus.Exclusive
                                         : WlrKeyboardFocus.None

    function titleText() {
        if (window.kind === "confirmation")
            return "Pairing request";
        if (window.kind === "authorization")
            return "Allow connection?";
        if (window.kind === "service")
            return "Allow service?";
        if (window.kind === "passkey")
            return "Enter passkey";
        if (window.kind === "pincode")
            return "Enter PIN";
        return "Pairing code";
    }

    function bodyText() {
        if (window.kind === "confirmation")
            return "Confirm this code matches the one on " + window.deviceText + ".";
        if (window.kind === "authorization")
            return window.deviceText + " wants to connect to this computer.";
        if (window.kind === "service") {
            var service = window.authRequest && window.authRequest.service
                          ? String(window.authRequest.service) : "a protected service";
            return window.deviceText + " requests access to " + service + ".";
        }
        if (window.kind === "passkey")
            return "Enter the passkey shown on " + window.deviceText + ".";
        if (window.kind === "pincode")
            return "Enter the PIN shown on " + window.deviceText + ".";
        if (window.kind === "display-pincode")
            return "Enter this PIN on " + window.deviceText + ".";
        return "Enter this code on " + window.deviceText + ".";
    }

    function canAccept() {
        return !window.inputKind || window.entered.trim() !== "";
    }

    function accept() {
        if (!window.authRequest)
            return;
        if (window.displayKind) {
            window.dismissDisplay();
            return;
        }
        if (!window.canAccept())
            return;
        window.respond(window.authRequest.id, true, window.entered.trim());
    }

    function deny() {
        if (!window.authRequest)
            return;
        if (window.displayKind) {
            window.dismissDisplay();
            return;
        }
        window.respond(window.authRequest.id, false, "");
    }

    onAuthRequestChanged: {
        window.entered = "";
        if (!window.authRequest)
            return;
        Qt.callLater(function () {
            if (window.inputKind)
                input.forceActiveFocus();
            else
                keyCatcher.forceActiveFocus();
        });
    }

    MouseArea {
        anchors.fill: parent
        onClicked: window.deny()
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: window.showing

        Keys.onPressed: function (event) {
            if (event.key === Qt.Key_Escape) {
                window.deny();
                event.accepted = true;
            } else if (event.key === Qt.Key_Return
                       || event.key === Qt.Key_Enter) {
                window.accept();
                event.accepted = true;
            }
        }
    }

    Rectangle {
        id: card
        width: 380
        height: content.implicitHeight + 38
        anchors.centerIn: parent
        radius: Theme.panelRadius
        color: Theme.alpha(Theme.background, 0.985)
        border.width: 1
        border.color: Theme.alpha(Theme.primary, 0.38)

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Column {
            id: content
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 19
            spacing: 12

            Row {
                spacing: 11

                Rectangle {
                    width: 34
                    height: 34
                    radius: 10
                    color: Theme.alpha(Theme.primary, 0.16)
                    border.width: 1
                    border.color: Theme.alpha(Theme.primary, 0.32)

                    Text {
                        anchors.centerIn: parent
                        text: "\uf293"
                        color: Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(15)
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        text: window.titleText()
                        color: Theme.onSurface
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSize(13)
                        font.weight: Font.DemiBold
                    }

                    Text {
                        width: 270
                        text: window.deviceText
                        color: Theme.outlineVariant
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }
                }
            }

            Text {
                width: parent.width
                text: window.bodyText()
                color: Theme.onSurfaceVariant
                wrapMode: Text.WordWrap
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                lineHeight: 1.2
            }

            Text {
                visible: window.code !== ""
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: window.code
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(25)
                font.letterSpacing: 5
            }

            Rectangle {
                visible: window.inputKind
                width: parent.width
                height: 38
                radius: 10
                color: Theme.alpha(Theme.surfaceContainer, 0.9)
                border.width: 1
                border.color: input.activeFocus
                              ? Theme.alpha(Theme.secondary, 0.6)
                              : Theme.alpha(Theme.onSurface, 0.1)

                TextInput {
                    id: input
                    anchors.fill: parent
                    anchors.leftMargin: 11
                    anchors.rightMargin: 11
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.onSurface
                    selectionColor: Theme.secondary
                    selectedTextColor: Theme.background
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.uiBody
                    maximumLength: window.kind === "passkey" ? 6 : 16
                    inputMethodHints: window.kind === "passkey"
                                      ? Qt.ImhDigitsOnly : Qt.ImhNone
                    onTextChanged: window.entered = text
                    onAccepted: window.accept()

                    Keys.onEscapePressed: window.deny()

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: input.text === ""
                        text: window.kind === "passkey" ? "Passkey" : "PIN"
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.uiBody
                    }
                }
            }

            Row {
                width: parent.width
                spacing: 9
                layoutDirection: Qt.RightToLeft

                Rectangle {
                    width: 92
                    height: 34
                    radius: 9
                    color: allowTouch.containsMouse && window.canAccept()
                           ? Theme.alpha(Theme.primary, 0.28)
                           : Theme.alpha(Theme.primary, 0.16)
                    border.width: 1
                    border.color: Theme.alpha(Theme.primary,
                                              window.canAccept() ? 0.5 : 0.2)
                    opacity: window.canAccept() ? 1 : 0.5

                    Text {
                        anchors.centerIn: parent
                        text: window.displayKind ? "OK" : "Allow"
                        color: Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSm
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: allowTouch
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: window.canAccept()
                        cursorShape: Qt.PointingHandCursor
                        onClicked: window.accept()
                    }
                }

                Rectangle {
                    visible: !window.displayKind
                    width: 92
                    height: 34
                    radius: 9
                    color: denyTouch.containsMouse
                           ? Theme.alpha(Theme.onSurface, 0.1)
                           : Theme.alpha(Theme.surfaceContainer, 0.8)
                    border.width: 1
                    border.color: Theme.alpha(Theme.onSurface, 0.12)

                    Text {
                        anchors.centerIn: parent
                        text: "Deny"
                        color: Theme.onSurfaceVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSm
                    }

                    MouseArea {
                        id: denyTouch
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: window.deny()
                    }
                }
            }
        }
    }
}
