import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris

Item {
    id: root

    property MediaController media: null

    implicitWidth: 356
    implicitHeight: content.implicitHeight + Theme.panelPadding * 2

    readonly property var player: media ? media.player : null
    readonly property real shownPosition: media
                                          ? (media.seeking ? media.seekPreview : media.position)
                                          : 0
    readonly property real shownLength: media ? media.length : 0
    readonly property bool multiple: media ? media.players.length > 1 : false
    property bool sourceMenuOpen: false

    function selectSource(source) {
        if (root.media)
            root.media.select(source);
        root.sourceMenuOpen = false;
    }

    onMultipleChanged: {
        if (!multiple)
            sourceMenuOpen = false;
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
        spacing: 13

        PanelHeader {
            width: parent.width
            title: "Now playing"
            meta: root.player ? root.player.identity : ""
        }

        // Source switcher. The button opens an in-panel list so a long
        // source list can scroll without changing the popup size.
        Rectangle {
            id: sourceButton
            width: parent.width
            height: 30
            radius: 8
            visible: root.multiple
            color: sourceTouch.containsMouse || root.sourceMenuOpen
                   ? Theme.alpha(Theme.onSurface, 0.06)
                   : Theme.alpha(Theme.onSurface, 0.03)
            border.width: 1
            border.color: root.sourceMenuOpen
                          ? Theme.alpha(Theme.primary, 0.35)
                          : Theme.alpha(Theme.onSurface, 0.07)

            Text {
                id: sourceLabel
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.right: sourceCount.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: root.player && root.player.identity !== ""
                      ? root.player.identity
                      : "Choose source"
                color: root.sourceMenuOpen ? Theme.primary : Theme.onSurfaceVariant
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
                font.weight: Font.Medium
            }

            Text {
                id: sourceCount
                anchors.right: sourceChevron.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: root.media ? root.media.players.length : ""
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }

            Text {
                id: sourceChevron
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: root.sourceMenuOpen ? "\uf106" : "\uf107"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: 9
            }

            MouseArea {
                id: sourceTouch
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.sourceMenuOpen = !root.sourceMenuOpen
            }
        }

        Item {
            id: body
            width: parent.width
            height: overview.implicitHeight

            Column {
                id: overview
                width: parent.width
                visible: !root.sourceMenuOpen
                spacing: 13

        ClippingRectangle {
            id: art
            width: parent.width
            height: 150
            radius: 12
            color: Theme.alpha(Theme.secondary, 0.16)
            border.width: 1
            border.color: Theme.alpha(Theme.onSurface, 0.08)

            Rectangle {
                anchors.fill: parent
                visible: !artImage.visible
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Theme.alpha(Theme.secondary, 0.28) }
                    GradientStop { position: 1.0; color: Theme.alpha(Theme.primary, 0.22) }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: !artImage.visible
                text: "\uf001"
                color: Theme.alpha(Theme.onSurface, 0.45)
                font.family: Theme.fontFamily
                font.pixelSize: 34
            }

            Image {
                id: artImage
                anchors.fill: parent
                visible: source !== "" && status === Image.Ready
                source: root.media ? root.media.artUrl : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 48
                visible: artImage.visible
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 1.0; color: Theme.alpha(Theme.background, 0.72) }
                }
            }
        }

        Column {
            width: parent.width
            spacing: 4

            Text {
                width: parent.width
                text: root.media && root.media.title !== ""
                      ? root.media.title
                      : "Nothing playing"
                color: root.player ? Theme.onSurface : Theme.outlineVariant
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }

            Text {
                width: parent.width
                text: root.media && root.media.artist !== ""
                      ? root.media.artist
                      : root.player && root.player.identity !== ""
                        ? "Playing on " + root.player.identity
                        : "Start something in your player"
                color: Theme.secondary
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontMd
            }

            Text {
                width: parent.width
                visible: root.media && root.media.album !== ""
                text: root.media ? root.media.album : ""
                color: Theme.outlineVariant
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSm
            }
        }

        Column {
            width: parent.width
            spacing: 2

            Slider {
                width: parent.width
                visible: root.shownLength > 0
                trackHeight: 4
                knobSize: 12
                interactive: root.media !== null && root.media.canSeek
                value: root.shownPosition
                to: root.shownLength > 0 ? root.shownLength : 1
                onMoved: function (value) {
                    if (!root.media)
                        return;
                    if (!root.media.seeking)
                        root.media.beginSeek(value);
                    else
                        root.media.updateSeek(value);
                }
                onCommitted: function (value) {
                    if (root.media)
                        root.media.commitSeek(value);
                }
            }

            Item {
                width: parent.width
                height: 13

                Text {
                    anchors.left: parent.left
                    text: root.media ? root.media.format(root.shownPosition) : "0:00"
                    color: root.media && root.media.seeking ? Theme.primary : Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }

                Text {
                    anchors.right: parent.right
                    text: root.shownLength > 0 ? root.media.format(root.shownLength) : "live"
                    color: Theme.outlineVariant
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                }
            }
        }

        Item {
            width: parent.width
            height: 40

            Row {
                anchors.centerIn: parent
                spacing: 14

                component IconButton: Item {
                    id: glyphButton
                    property string glyph: ""
                    property bool active: false
                    property bool available: true
                    signal activated()

                    width: 22
                    height: 22

                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        color: glyphButton.active
                               ? Theme.alpha(Theme.primary, 0.16)
                               : glyphTouch.containsMouse && glyphButton.available
                                 ? Theme.alpha(Theme.onSurface, 0.07)
                                 : "transparent"
                    }

                    Text {
                        anchors.centerIn: parent
                        text: glyphButton.glyph
                        color: !glyphButton.available
                               ? Theme.outlineVariant
                               : glyphButton.active ? Theme.primary : Theme.onSurfaceVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: glyphTouch
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: glyphButton.available
                        cursorShape: Qt.PointingHandCursor
                        onClicked: glyphButton.activated()
                    }
                }

                IconButton {
                    glyph: "\uf074"
                    active: root.media ? root.media.shuffleOn : false
                    available: root.media ? root.media.canShuffle : false
                    onActivated: root.media.toggleShuffle()
                }

                IconButton {
                    glyph: "\uf04a"
                    available: root.player !== null && root.player.canGoPrevious
                    onActivated: root.media.previous()
                }

                Rectangle {
                    width: 36
                    height: 36
                    radius: 10
                    color: root.player && root.player.canTogglePlaying
                           ? Theme.primary
                           : Theme.alpha(Theme.onSurface, 0.12)

                    Text {
                        anchors.centerIn: parent
                        text: root.player && root.player.isPlaying
                              ? "\uf04c"
                              : "\uf04b"
                        color: Theme.background
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: root.player !== null && root.player.canTogglePlaying
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.media.toggle()
                    }
                }

                IconButton {
                    glyph: "\uf04e"
                    available: root.player !== null && root.player.canGoNext
                    onActivated: root.media.next()
                }

                IconButton {
                    // F0458 is repeat-once; F0457 is repeat-off (loop with slash).
                    glyph: root.media && root.media.loopState === MprisLoopState.Track
                           ? String.fromCodePoint(0xF0458)
                           : String.fromCodePoint(0xF0456)
                    active: root.media !== null && root.media.loopState !== MprisLoopState.None
                    available: root.media ? root.media.canLoop : false
                    onActivated: root.media.cycleLoop()
                }
            }
        }
            }

            Rectangle {
                id: sourceMenu
                anchors.fill: parent
                visible: root.sourceMenuOpen
                radius: 12
                color: Theme.alpha(Theme.onSurface, 0.025)
                border.width: 1
                border.color: Theme.alpha(Theme.onSurface, 0.07)

                ListView {
                    id: sourceList
                    anchors.fill: parent
                    anchors.margins: 6
                    clip: true
                    spacing: 4
                    model: root.media ? root.media.players : []

                    delegate: Rectangle {
                        id: sourceRow
                        required property var modelData
                        readonly property bool selected: root.player === modelData

                        width: sourceList.width
                        height: 48
                        radius: 8
                        color: selected
                               ? Theme.alpha(Theme.primary, 0.13)
                               : sourceTouchRow.containsMouse
                                 ? Theme.alpha(Theme.onSurface, 0.05)
                                 : "transparent"

                        Column {
                            anchors.left: parent.left
                            anchors.leftMargin: 10
                            anchors.right: sourceCheck.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Text {
                                width: parent.width
                                text: sourceRow.modelData.identity
                                color: sourceRow.selected ? Theme.primary : Theme.onSurface
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontMd
                                font.weight: Font.Medium
                            }

                            Text {
                                width: parent.width
                                text: sourceRow.modelData.trackTitle !== ""
                                      ? sourceRow.modelData.trackTitle
                                      : sourceRow.modelData.isPlaying ? "Playing" : "Paused"
                                color: Theme.outlineVariant
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontXs
                            }
                        }

                        Text {
                            id: sourceCheck
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            visible: sourceRow.selected
                            text: "\uf00c"
                            color: Theme.primary
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                        }

                        MouseArea {
                            id: sourceTouchRow
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectSource(sourceRow.modelData)
                        }
                    }
                }
            }
        }
    }
}
