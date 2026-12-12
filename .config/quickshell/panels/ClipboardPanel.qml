import QtQuick
import "../core"
import "../components"

// Clipboard history backed by cliphist. The shell runs the history watcher and
// hands the already-parsed rows in, so this file only renders and emits the
// copy/delete/pin intents. Pins are shell-side copies: they survive a wipe or
// a retention trim because their text lives in the shell data directory.
Item {
    id: root

    property var entries: []
    property var pinned: []
    property bool paused: false
    property bool active: false
    property var copy: function (id) {}
    property var copyText: function (text) {}
    property var pin: function (id) {}
    property var unpin: function (id) {}
    property var togglePaused: function () {}
    property var remove: function (id) {}
    property var clearAll: function () {}
    property var refresh: function () {}

    readonly property string needle: searchInput.text.trim().toLowerCase()

    // Fuzzy ranking: a prefix beats a word-start substring, which beats a
    // substring in the middle, which beats characters matched in order with
    // gaps. Every match still returns a score so ties keep history order.
    function matchScore(entry) {
        if (root.needle === "")
            return 0;
        var hay = String(entry.preview || "").toLowerCase();
        if (hay === "")
            return -1;

        var at = hay.indexOf(root.needle);
        // Prefix ties keep history order instead of ranking short strings.
        if (at === 0)
            return 4000;
        if (at > 0) {
            var boundary = /[\s\-_\/.,:;()\[\]{}|]/.test(hay.charAt(at - 1));
            return (boundary ? 3000 : 2000) - Math.min(at, 200) * 2;
        }

        // Subsequence fallback: score adjacent runs, word starts and gaps.
        var score = 0;
        var from = 0;
        var previous = -1;
        var streak = 0;
        for (var i = 0; i < root.needle.length; i++) {
            var found = hay.indexOf(root.needle.charAt(i), from);
            if (found < 0)
                return -1;
            if (found === previous + 1) {
                streak++;
                score += 8 + Math.min(streak, 5) * 4;
            } else {
                streak = 0;
                score += 2;
                if (found === 0
                        || /[\s\-_\/.,:;()\[\]{}|]/.test(hay.charAt(found - 1)))
                    score += 10;
                score -= Math.min(found - from, 12) * 0.5;
            }
            previous = found;
            from = found + 1;
        }
        return 1000 + Math.min(score, 900);
    }

    function ranked(rows) {
        if (root.needle === "")
            return rows;
        var scored = [];
        for (var i = 0; i < rows.length; i++) {
            var score = root.matchScore(rows[i]);
            if (score >= 0)
                scored.push({ "entry": rows[i], "score": score, "order": i });
        }
        scored.sort(function (a, b) {
            return b.score - a.score || a.order - b.order;
        });
        return scored.map(function (item) { return item.entry; });
    }

    readonly property var visiblePinned: ranked(root.pinned)
    readonly property var visibleEntries: ranked(root.entries)

    readonly property int visibleCount: visiblePinned.length + visibleEntries.length

    implicitWidth: 420
    implicitHeight: content.implicitHeight + Theme.panelPadding * 2

    PanelBackground {
        anchors.fill: parent
    }

    component ClipRow: Rectangle {
        id: clipRow

        property var entry: null
        property bool isPinned: false

        signal activated()
        signal pinToggled()
        signal removed()

        width: listColumn.width
        height: Math.max(40, rowText.implicitHeight + 16)
        radius: 8

        Accessible.role: Accessible.ListItem
        Accessible.name: clipRow.entry
                         ? String(clipRow.entry.preview) : ""
        Accessible.description: clipRow.isPinned ? "Pinned" : ""
        color: rowTouch.containsMouse
               ? Theme.alpha(Theme.primary, 0.10)
               : Theme.alpha(Theme.onSurface, 0.025)
        border.width: 1
        border.color: clipRow.isPinned
                      ? Theme.alpha(Theme.primary, 0.22)
                      : Theme.alpha(Theme.onSurface, 0.05)

        Behavior on color {
            ColorAnimation { duration: Theme.animFast }
        }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            visible: clipRow.entry && clipRow.entry.image === true
            text: "\uf03e"
            color: Theme.tertiary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(13)
        }

        Text {
            id: rowText
            anchors.left: parent.left
            anchors.leftMargin: clipRow.entry && clipRow.entry.image === true ? 30 : 10
            anchors.right: actions.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: clipRow.entry ? clipRow.entry.preview : ""
            color: Theme.onSurface
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontMd
        }

        Row {
            id: actions
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            // Pins keep their text, so images cannot be pinned.
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: !(clipRow.entry && clipRow.entry.image === true)
                text: "\uf08d"
                color: pinTouch.containsMouse || clipRow.isPinned
                       ? Theme.primary : Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(11)

                MouseArea {
                    id: pinTouch
                    anchors.fill: parent
                    anchors.margins: -7
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: clipRow.pinToggled()
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: !clipRow.isPinned
                text: "\uf00d"
                color: deleteTouch.containsMouse ? Theme.error : Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(11)

                MouseArea {
                    id: deleteTouch
                    anchors.fill: parent
                    anchors.margins: -7
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: clipRow.removed()
                }
            }
        }

        MouseArea {
            id: rowTouch
            anchors.fill: parent
            anchors.rightMargin: actions.width + 20
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: clipRow.activated()
        }
    }

    Column {
        id: content
        anchors.top: parent.top
        anchors.topMargin: Theme.panelPadding
        anchors.left: parent.left
        anchors.leftMargin: Theme.panelPadding
        width: parent.width - Theme.panelPadding * 2
        spacing: 11

        Item {
            width: parent.width
            height: 18

            PanelHeader {
                width: parent.width - headerActions.width - 12
                title: "Clipboard"
                meta: root.visibleCount + (root.visibleCount === 1 ? " item" : " items")
                      + (root.paused ? " · paused" : "")
            }

            Row {
                id: headerActions
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.paused ? "Resume" : "Pause"
                    color: pauseTouch.containsMouse
                           ? Theme.primary
                           : (root.paused ? Theme.warning : Theme.secondary)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs

                    MouseArea {
                        id: pauseTouch
                        anchors.fill: parent
                        anchors.margins: -5
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.togglePaused()
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.entries.length > 0 || root.pinned.length > 0
                    text: "Clear all"
                    color: clearTouch.containsMouse ? Theme.primary : Theme.secondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs

                    MouseArea {
                        id: clearTouch
                        anchors.fill: parent
                        anchors.margins: -5
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.clearAll()
                    }
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.08)
        }

        Rectangle {
            width: parent.width
            height: 34
            visible: root.entries.length > 0 || root.pinned.length > 0
            radius: 8
            color: Theme.alpha(Theme.surfaceContainer, 0.9)
            border.width: 1
            border.color: Theme.alpha(Theme.onSurface, 0.07)

            Text {
                id: searchIcon
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: "\uf002"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize(12)
            }

            TextInput {
                id: searchInput
                anchors.left: searchIcon.right
                anchors.leftMargin: 8
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.onSurface
                selectionColor: Theme.secondary
                selectedTextColor: Theme.background
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                clip: true

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: searchInput.text === ""
                    text: "Search copies…"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                }

                Keys.onEscapePressed: {
                    if (searchInput.text !== "")
                        searchInput.text = "";
                }
            }
        }

        Flickable {
            id: list
            width: parent.width
            height: root.visibleCount > 0
                    ? Math.min(listColumn.implicitHeight, 430) : 0
            contentWidth: width
            contentHeight: listColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            visible: root.visibleCount > 0

            Column {
                id: listColumn
                width: list.width
                spacing: 4

                Repeater {
                    model: root.visiblePinned

                    delegate: ClipRow {
                        required property var modelData

                        entry: modelData
                        isPinned: true
                        onActivated: root.copyText(modelData.text)
                        onPinToggled: root.unpin(modelData.id)
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    visible: root.visiblePinned.length > 0 && root.visibleEntries.length > 0
                    color: Theme.alpha(Theme.onSurface, 0.07)
                }

                Repeater {
                    model: root.visibleEntries

                    delegate: ClipRow {
                        required property var modelData

                        entry: modelData
                        isPinned: false
                        onActivated: root.copy(modelData.id)
                        onPinToggled: root.pin(modelData.id)
                        onRemoved: root.remove(modelData.id)
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: 110
            visible: root.visibleCount === 0

            Column {
                anchors.centerIn: parent
                spacing: 8

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "\uf328"
                    color: Theme.alpha(Theme.onSurface, 0.16)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize(28)
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.needle !== "" ? "No matching copies"
                          : (root.paused ? "Recording is paused" : "Nothing copied yet")
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSm
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.needle !== "" ? "Try fewer letters"
                          : (root.paused
                             ? "Resume above to record new copies"
                             : "cliphist keeps recent copies")
                    color: Theme.alpha(Theme.onSurfaceVariant, 0.6)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }
        }

        Item {
            width: parent.width
            height: 14

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 2
                text: root.paused ? "Watchers stopped"
                      : "Click an item to copy · pin keeps it"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }
        }
    }
}
