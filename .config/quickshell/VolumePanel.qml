import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Item {
    id: root

    implicitWidth: 348
    implicitHeight: content.implicitHeight + Theme.panelPadding * 2

    property bool showOutputs: false
    property bool showInputs: false

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var sinkAudio: sink && sink.audio ? sink.audio : null
    readonly property var sourceAudio: source && source.audio ? source.audio : null

    function nodeLabel(node) {
        if (!node)
            return "";
        if (node.properties) {
            var described = node.properties["node.description"];
            if (described)
                return described;
        }
        return node.description || node.nickname || node.name || "Audio device";
    }

    readonly property var outputs: {
        var nodes = Pipewire.nodes.values;
        return nodes.filter(function (node) {
            return !node.isStream && node.isSink && node.audio;
        });
    }

    readonly property var inputs: {
        var nodes = Pipewire.nodes.values;
        return nodes.filter(function (node) {
            return !node.isStream && !node.isSink && node.audio;
        });
    }

    function isOwnStream(node) {
        if (!node.properties)
            return false;
        var app = node.properties["application.name"] || "";
        var binary = node.properties["application.process.binary"] || "";
        return app.toLowerCase().indexOf("quickshell") >= 0
                || binary.toLowerCase().indexOf("quickshell") >= 0;
    }

    function streamName(node) {
        if (node.properties && node.properties["application.name"])
            return node.properties["application.name"];
        if (node.properties && node.properties["application.process.binary"])
            return node.properties["application.process.binary"];
        if (node.description)
            return node.description;
        return node.nickname ? node.nickname : "Audio stream";
    }

    function streamIsInput(node) {
        return node.properties
                && node.properties["media.class"] === "Stream/Input/Audio";
    }

    function streamKey(node) {
        var props = node.properties ? node.properties : ({});
        var app = (props["application.name"]
                   || props["application.process.binary"]
                   || root.streamName(node)).trim().toLowerCase();
        return app + "|" + (root.streamIsInput(node) ? "in" : "out");
    }

    function streamCorked(node) {
        if (!node.properties)
            return false;
        // PipeWire may hand this back as a boolean or as the string "true".
        var value = node.properties["pulse.corked"];
        return value === true || value === 1 || value === "true";
    }

    // Browsers expose one stream per tab, including paused embeds and iframes.
    // Wayle shows one row per application, so collapse streams by app and
    // prefer the one that is actually playing.
    readonly property var streams: {
        var nodes = Pipewire.nodes.values;
        var raw = nodes.filter(function (node) {
            if (!node.isStream || !node.audio || root.isOwnStream(node))
                return false;

            var props = node.properties ? node.properties : ({});
            var mediaClass = props["media.class"] || "";
            if (mediaClass !== "Stream/Output/Audio"
                    && mediaClass !== "Stream/Input/Audio")
                return false;

            // Only real applications. Event sounds and internal streams often
            // have no application identity and show up as "Audio stream".
            var app = (props["application.name"]
                       || props["application.process.binary"]
                       || "").trim();
            if (app === "" || app.toLowerCase() === "audio stream")
                return false;
            return true;
        });

        var groups = [];
        var seen = {};
        for (var i = 0; i < raw.length; i++) {
            var node = raw[i];
            var key = root.streamKey(node);
            if (seen[key] === undefined) {
                seen[key] = groups.length;
                groups.push({
                    "key": key,
                    "name": root.streamName(node),
                    "isInput": root.streamIsInput(node),
                    "primary": node,
                    "nodes": [node]
                });
            } else {
                var group = groups[seen[key]];
                group.nodes.push(node);
                if (root.streamCorked(group.primary) && !root.streamCorked(node))
                    group.primary = node;
            }
        }
        return groups.slice(0, 6);
    }

    function selectOutput(node) {
        if (!node)
            return;
        Pipewire.preferredDefaultAudioSink = node;
        root.showOutputs = false;
    }

    function selectInput(node) {
        if (!node)
            return;
        Pipewire.preferredDefaultAudioSource = node;
        root.showInputs = false;
    }

    // Collected outside the tracker binding so tracking a node cannot
    // retrigger the property and loop.
    property var trackedNodes: []

    function refreshTrackedNodes() {
        var list = [];
        if (Pipewire.defaultAudioSink)
            list.push(Pipewire.defaultAudioSink);
        if (Pipewire.defaultAudioSource)
            list.push(Pipewire.defaultAudioSource);

        var nodes = Pipewire.nodes.values;
        for (var i = 0; i < nodes.length; i++) {
            var node = nodes[i];
            if (!node.audio)
                continue;
            if (node.isStream && !root.isOwnStream(node))
                list.push(node);
        }
        root.trackedNodes = list;
    }

    Component.onCompleted: refreshTrackedNodes()

    Connections {
        target: Pipewire.nodes
        function onValuesChanged() { root.refreshTrackedNodes(); }
    }

    PwObjectTracker {
        objects: root.trackedNodes
    }

    PanelBackground {
        anchors.fill: parent
    }

    Column {
        id: content
        anchors.top: parent.top
        anchors.topMargin: Theme.panelPadding
        anchors.left: parent.left
        anchors.leftMargin: Theme.panelPadding
        width: parent.width - Theme.panelPadding * 2
        spacing: 10

        PanelHeader {
            width: parent.width
            title: "Audio"
            meta: root.sink ? root.nodeLabel(root.sink) : "No output"
        }

        AudioDeviceCard {
            width: parent.width
            label: "Output"
            icon: root.sinkAudio && root.sinkAudio.muted ? "\uf026" : "\uf028"
            accent: Theme.primary
            node: root.sink
            audio: root.sinkAudio
            devices: root.outputs
            current: root.sink
            expanded: root.showOutputs
            onToggleRequested: {
                root.showOutputs = !root.showOutputs;
                if (root.showOutputs)
                    root.showInputs = false;
            }
            onDeviceSelected: function (device) { root.selectOutput(device); }
        }

        AudioDeviceCard {
            width: parent.width
            label: "Input"
            icon: root.sourceAudio && root.sourceAudio.muted ? "\uf131" : "\uf130"
            accent: Theme.secondary
            node: root.source
            audio: root.sourceAudio
            devices: root.inputs
            current: root.source
            expanded: root.showInputs
            onToggleRequested: {
                root.showInputs = !root.showInputs;
                if (root.showInputs)
                    root.showOutputs = false;
            }
            onDeviceSelected: function (device) { root.selectInput(device); }
        }

        Item {
            width: parent.width
            height: 26

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Open mixer"
                color: Theme.secondary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.underline: mixerTouch.containsMouse

                MouseArea {
                    id: mixerTouch
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached(["pwvucontrol"])
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                BarButton {
                    icon: root.sinkAudio && root.sinkAudio.muted ? "\uf026" : "\uf028"
                    label: root.sinkAudio && root.sinkAudio.muted ? "Unmute out" : "Mute out"
                    active: root.sinkAudio ? root.sinkAudio.muted : false
                    accent: Theme.error
                    horizontalPadding: 6
                    iconSize: 11
                    labelSize: Theme.fontXs
                    onClicked: {
                        if (root.sinkAudio)
                            root.sinkAudio.muted = !root.sinkAudio.muted;
                    }
                }

                BarButton {
                    icon: root.sourceAudio && root.sourceAudio.muted ? "\uf131" : "\uf130"
                    label: root.sourceAudio && root.sourceAudio.muted ? "Unmute mic" : "Mute mic"
                    active: root.sourceAudio ? root.sourceAudio.muted : false
                    accent: Theme.error
                    horizontalPadding: 6
                    iconSize: 11
                    labelSize: Theme.fontXs
                    onClicked: {
                        if (root.sourceAudio)
                            root.sourceAudio.muted = !root.sourceAudio.muted;
                    }
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.08)
        }

        Text {
            width: parent.width
            text: "APPLICATIONS"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            font.weight: Font.DemiBold
            font.letterSpacing: 1
        }

        Text {
            visible: root.streams.length === 0
            width: parent.width
            text: "No active audio streams"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
        }

        Repeater {
            model: root.streams

            delegate: Item {
                id: streamRow
                required property var modelData

                readonly property var group: streamRow.modelData
                readonly property var audio: streamRow.group.primary
                                                   && streamRow.group.primary.audio
                                                   ? streamRow.group.primary.audio : null
                readonly property bool isInput: streamRow.group.isInput

                width: content.width
                height: 46

                Text {
                    id: streamIcon
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: streamRow.isInput ? "\uf130" : "\uf001"
                    color: streamRow.isInput ? Theme.secondary : Theme.onSurfaceVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }

                Text {
                    id: streamMute
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: streamRow.audio && streamRow.audio.muted
                          ? "\uf026"
                          : "\uf028"
                    color: streamRow.audio && streamRow.audio.muted
                           ? Theme.error
                           : Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: 11

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!streamRow.audio)
                                return;
                            var muted = !streamRow.audio.muted;
                            for (var i = 0; i < streamRow.group.nodes.length; i++) {
                                var node = streamRow.group.nodes[i];
                                if (node.audio)
                                    node.audio.muted = muted;
                            }
                        }
                    }
                }

                Column {
                    anchors.left: streamIcon.right
                    anchors.leftMargin: 9
                    anchors.right: streamMute.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Item {
                        width: parent.width
                        height: 14

                        Text {
                            anchors.left: parent.left
                            anchors.right: streamPercent.left
                            anchors.rightMargin: 6
                            text: streamRow.group.name
                            color: Theme.onSurface
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSm
                        }

                        Text {
                            id: streamPercent
                            anchors.right: parent.right
                            text: streamRow.audio
                                  ? Math.round(streamRow.audio.volume * 100) + "%"
                                  : ""
                            color: Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontXs
                        }
                    }

                    Slider {
                        width: parent.width
                        trackHeight: 3
                        knobSize: 9
                        fillColor: streamRow.isInput ? Theme.secondary : Theme.primary
                        value: streamRow.audio ? streamRow.audio.volume : 0
                        to: 1.0
                        onMoved: function (value) {
                            for (var i = 0; i < streamRow.group.nodes.length; i++) {
                                var node = streamRow.group.nodes[i];
                                if (node.audio)
                                    node.audio.volume = value;
                            }
                        }
                    }
                }
            }
        }
    }
}
