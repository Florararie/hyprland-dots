import QtQuick
import Quickshell
import Quickshell.Io
import "../core/Actions.js" as Actions
import "../core"

// A user-defined module: runs a shell command and renders its output in the
// bar. Poll mode re-runs on an interval; watch mode keeps one process alive
// and updates on each line. JSON output can drive {{ field }} templates.
Item {
    id: root

    property var definition: null
    property var settings: null
    property var media: null

    property string raw: ""
    property var payload: null
    property bool streamStarted: false
    property int streamSeen: 0

    readonly property string command: definition ? definition.command : ""
    readonly property string mode: definition ? definition.mode : "poll"
    readonly property int interval: definition ? definition.interval : 5000
    readonly property string format: definition && definition.format !== ""
                                    ? definition.format : "{{ output }}"

    readonly property string displayText: {
        var parsed = root.payload;
        if (parsed && typeof parsed === "object" && typeof parsed.text === "string")
            return parsed.text;
        var out = root.format;
        out = out.replace(/\{\{\s*output\s*\}\}/g, root.raw);
        out = out.replace(/\{\{\s*([A-Za-z0-9_.]+)\s*\}\}/g,
                          function (match, path) {
                              var parts = path.split(".");
                              var value = parsed;
                              for (var i = 0; i < parts.length; i++) {
                                  if (value === null || value === undefined
                                          || typeof value !== "object")
                                      return "";
                                  value = value[parts[i]];
                              }
                              return value === undefined || value === null
                                     ? "" : String(value);
                          });
        return out;
    }

    readonly property bool empty: root.raw === "" || root.raw === "0"
                                  || root.raw.toLowerCase() === "false"
    readonly property bool hidden: definition !== null
                                   && definition.hideIfEmpty === true
                                   && empty

    readonly property string iconName: definition ? definition.icon : ""
    readonly property bool hasThemeIcon: root.iconName !== ""
                                         && (root.iconName.charAt(0) === "/"
                                             || Quickshell.hasThemeIcon(root.iconName))
    readonly property string iconPath: {
        if (!root.hasThemeIcon)
            return "";
        if (root.iconName.charAt(0) === "/")
            return "file://" + root.iconName;
        return Quickshell.iconPath(root.iconName, "");
    }
    readonly property string glyph: root.hasThemeIcon ? "" : root.iconName

    readonly property real iconSlot: iconImage.visible ? iconImage.width : 0
    readonly property real glyphSlot: glyphText.visible ? glyphText.implicitWidth : 0
    readonly property real labelSlot: labelText.visible ? labelText.implicitWidth : 0
    readonly property int slotCount: (iconSlot > 0 ? 1 : 0)
                                     + (glyphSlot > 0 ? 1 : 0)
                                     + (labelSlot > 0 ? 1 : 0)

    implicitWidth: root.hidden ? 0
                               : 16 + iconSlot + glyphSlot + labelSlot
                                 + Math.max(0, slotCount - 1) * 6
    implicitHeight: 30
    // The module sits inside a Loader, which does not size its item here;
    // without this the item and its children stay zero-width.
    width: root.implicitWidth
    height: root.implicitHeight
    visible: !root.hidden

    function parse(text) {
        var trimmed = String(text).trim();
        root.raw = trimmed;
        if (trimmed.charAt(0) === "{" || trimmed.charAt(0) === "[") {
            try {
                root.payload = JSON.parse(trimmed);
            } catch (error) {
                root.payload = null;
            }
        } else {
            root.payload = null;
        }
    }

    function consumeStream(text) {
        var value = String(text);
        if (!root.streamStarted) {
            root.streamStarted = true;
            root.streamSeen = 0;
        }
        if (value.length <= root.streamSeen)
            return;
        var fresh = value.substring(root.streamSeen);
        root.streamSeen = value.length;
        var lines = fresh.split("\n");
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim();
            if (line !== "")
                root.parse(line);
        }
    }

    function runPoll() {
        if (!root.definition || root.command === "" || pollProc.running)
            return;
        pollProc.running = true;
    }

    function startWatch() {
        if (!root.definition || root.command === "" || watchProc.running)
            return;
        root.streamStarted = false;
        root.streamSeen = 0;
        watchProc.running = true;
    }

    function refresh() {
        if (root.mode === "poll")
            root.runPoll();
    }

    // Click and scroll fields take a shell command, or `action:<name>` from
    // the shared Actions.js table so a custom module can drive the same power
    // and media actions as the menus and IPC without duplicating commands.
    function runAction(action) {
        var text = String(action || "").trim();
        if (text === "")
            return;
        if (text.indexOf("action:") === 0) {
            var name = text.substring(7).trim();
            var power = Actions.power(name, root.settings
                                      ? root.settings.powerCustomActions : "");
            if (power) {
                Quickshell.execDetached(["bash", "-c",
                    Actions.fullCommand(power, root.settings)]);
                return;
            }
            var mediaAction = Actions.media(name);
            if (mediaAction) {
                if (root.media
                        && typeof root.media[mediaAction.method] === "function") {
                    root.media[mediaAction.method]();
                } else {
                    console.warn("CustomModule: media controller unavailable for",
                                 name);
                }
                return;
            }
            console.warn("CustomModule: unknown action", name);
            return;
        }
        actionProc.exec(["sh", "-c", text]);
    }

    // Bindings for command and mode update after this handler runs, so the
    // first poll has to wait one event-loop turn. Without this, a module whose
    // settings arrive after the bar is built reads an empty command and stays
    // blank until the next interval.
    function startDefinition() {
        if (!root.definition)
            return;
        if (root.mode === "watch")
            root.startWatch();
        else
            root.runPoll();
    }

    onDefinitionChanged: {
        root.raw = "";
        root.payload = null;
        root.streamStarted = false;
        root.streamSeen = 0;
        Qt.callLater(root.startDefinition);
    }

    Component.onCompleted: Qt.callLater(root.startDefinition)

    Process {
        id: pollProc
        command: root.command !== "" ? ["sh", "-c", root.command] : []
        stdout: StdioCollector {
            id: pollOut
        }
        onExited: root.parse(pollOut.text)
    }

    Timer {
        interval: Math.max(500, root.interval)
        repeat: true
        running: root.definition !== null && root.mode === "poll"
                 && root.command !== ""
        onTriggered: root.runPoll()
    }

    Process {
        id: watchProc
        command: root.command !== "" ? ["sh", "-c", root.command] : []
        stdout: StdioCollector {
            id: watchOut
            waitForEnd: false
            onDataChanged: root.consumeStream(watchOut.text)
        }
        onExited: {
            if (root.definition && root.mode === "watch")
                watchRestart.restart();
        }
    }

    Timer {
        id: watchRestart
        interval: 1500
        onTriggered: root.startWatch()
    }

    Process {
        id: actionProc
        onExited: root.refresh()
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.buttonRadius
        color: touch.containsMouse
               ? Theme.overlay(0.065)
               : "transparent"

        Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }

    Row {
        id: content
        anchors.centerIn: parent
        width: Math.max(0, root.implicitWidth - 16)
        spacing: 6

        Image {
            id: iconImage
            anchors.verticalCenter: parent.verticalCenter
            width: 14
            height: 14
            visible: root.hasThemeIcon && status === Image.Ready
            source: root.iconPath
            sourceSize.width: 14
            sourceSize.height: 14
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }

        Text {
            id: glyphText
            anchors.verticalCenter: parent.verticalCenter
            visible: (!root.hasThemeIcon || !iconImage.visible)
                     && root.glyph !== ""
            text: root.glyph
            color: Theme.onSurfaceVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(12)
        }

        Text {
            id: labelText
            anchors.verticalCenter: parent.verticalCenter
            visible: root.displayText !== ""
            text: root.displayText
            color: Theme.onSurfaceVariant
            elide: Text.ElideRight
            maximumLineCount: 1
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
            font.weight: Font.Medium
        }
    }

    MouseArea {
        id: touch
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor

        onClicked: function (mouse) {
            if (!root.definition)
                return;
            if (mouse.button === Qt.RightButton)
                root.runAction(root.definition.rightClick);
            else
                root.runAction(root.definition.leftClick);
        }

        onWheel: function (wheel) {
            if (!root.definition)
                return;
            root.runAction(wheel.angleDelta.y > 0 ? root.definition.scrollUp
                                                  : root.definition.scrollDown);
        }
    }
}
