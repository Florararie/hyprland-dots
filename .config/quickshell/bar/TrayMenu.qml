import QtQuick
import Quickshell
import Quickshell.Wayland
import "../core"

PopupWindow {
    id: root

    property var handle: null
    property bool open: false
    property var anchorWindow: null
    property var anchorItem: null

    property var subEntry: null
    property var subAnchorItem: null
    property real subAnchorY: 0

    signal dismissed()

    readonly property bool submenuVisible: subEntry !== null
                                           && subOpener.children.values.length > 0
    readonly property int mainWidth: 236
    readonly property int subWidth: 208

    visible: open && handle !== null && anchorItem !== null
    color: "transparent"
    implicitWidth: mainWidth + (submenuVisible ? subWidth - 6 : 0)
    implicitHeight: Math.max(mainSurface.height,
                             submenuVisible ? subSurface.y + subSurface.height : 0)

    anchor.window: root.anchorWindow
    anchor.rect: {
        if (!root.anchorItem || !root.anchorWindow)
            return Qt.rect(0, 0, 0, 0);
        var point = root.anchorItem.mapToItem(root.anchorWindow.contentItem, 0, 0);
        // Anchor the window's left edge so a submenu can grow to the right
        // without moving the parent menu.
        return Qt.rect(point.x + root.anchorItem.width - root.mainWidth,
                       point.y, root.mainWidth, root.anchorItem.height);
    }
    anchor.edges: Edges.Bottom | Edges.Left
    anchor.gravity: Edges.Bottom | Edges.Right

    onVisibleChanged: {
        if (!visible)
            root.clearSubmenu();
    }

    function clearSubmenu() {
        root.subEntry = null;
        root.subAnchorItem = null;
    }

    function closeMenu() {
        root.clearSubmenu();
        root.dismissed();
    }

    // Fallback for when the popup surface itself holds keyboard focus.
    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.closeMenu()
    }

    QsMenuOpener {
        id: opener
        menu: root.handle
    }

    QsMenuOpener {
        id: subOpener
        menu: root.subEntry
    }


    component MenuRow: Rectangle {
        id: row

        property var entry: null
        property bool separator: entry !== null && entry.isSeparator
        property bool entryEnabled: entry !== null && entry.enabled
        property bool hasChildren: entry !== null && entry.hasChildren

        signal hovered()
        signal activated()

        height: separator ? 9 : 28
        radius: 6
        color: !separator && rowTouch.containsMouse && entryEnabled
               ? Theme.alpha(Theme.primary, 0.14)
               : "transparent"

        Rectangle {
            visible: row.separator
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            height: 1
            color: Theme.alpha(Theme.onSurface, 0.09)
        }

        Image {
            id: rowIcon
            visible: !row.separator && row.entry && row.entry.icon !== ""
            anchors.left: parent.left
            anchors.leftMargin: 9
            anchors.verticalCenter: parent.verticalCenter
            width: 14
            height: 14
            sourceSize.width: 14
            sourceSize.height: 14
            fillMode: Image.PreserveAspectFit
            source: row.entry && row.entry.icon !== "" ? row.entry.icon : ""
        }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: 30
            anchors.right: checkMark.visible ? checkMark.left
                                              : row.hasChildren ? arrow.left : parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            visible: !row.separator
            text: row.entry ? row.entry.text : ""
            color: row.entryEnabled ? Theme.onSurface : Theme.outlineVariant
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
        }

        Text {
            id: checkMark
            visible: !row.separator && row.entry && row.entry.checkState === Qt.Checked
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: "\uf00c"
            color: Theme.primary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(9)
        }

        Text {
            id: arrow
            visible: !row.separator && row.hasChildren
            anchors.right: parent.right
            anchors.rightMargin: 9
            anchors.verticalCenter: parent.verticalCenter
            text: "\uf105"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize(9)
        }

        MouseArea {
            id: rowTouch
            anchors.fill: parent
            hoverEnabled: true
            enabled: !row.separator && row.entryEnabled
            cursorShape: Qt.PointingHandCursor
            onEntered: row.hovered()
            onClicked: row.activated()
        }
    }

    // Main menu. Right-aligned inside the window so growing the window for a
    // submenu never shifts the parent.
    Rectangle {
        id: mainSurface
        x: 0
        y: 0
        width: root.mainWidth
        implicitHeight: mainColumn.implicitHeight + 12
        height: implicitHeight
        radius: 12
        color: Theme.alpha(Theme.background, 0.985)
        border.width: 1
        border.color: Theme.alpha(Theme.primary, 0.32)

        Rectangle {
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.topMargin: 1
            width: Math.max(0, parent.width - 48)
            height: 2
            radius: 1

            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Theme.alpha(Theme.primary, 0.6) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        Column {
            id: mainColumn
            x: 6
            y: 6
            width: 224

            Repeater {
                model: opener.children

                delegate: MenuRow {
                    id: mainRow
                    required property var modelData
                    width: mainColumn.width
                    entry: modelData
                    onHovered: {
                        if (modelData.hasChildren) {
                            root.subAnchorItem = mainRow;
                            root.subAnchorY = mainRow.y + mainColumn.y;
                            root.subEntry = modelData;
                        } else {
                            root.clearSubmenu();
                        }
                    }
                    onActivated: {
                        if (modelData.hasChildren) {
                            root.subAnchorItem = mainRow;
                            root.subAnchorY = mainRow.y + mainColumn.y;
                            root.subEntry = modelData;
                            return;
                        }
                        modelData.triggered();
                        root.closeMenu();
                    }
                }
            }
        }
    }

    // Child flyout, rendered in the same window but as its own floating card
    // that overlaps the parent by a few pixels.
    Rectangle {
        id: subSurface
        visible: root.submenuVisible
        x: root.mainWidth - 6
        y: Math.max(0, root.subAnchorY)
        width: root.subWidth
        implicitHeight: subColumn.implicitHeight + 12
        height: implicitHeight
        radius: 12
        color: Theme.alpha(Theme.background, 0.985)
        border.width: 1
        border.color: Theme.alpha(Theme.primary, 0.28)

        Rectangle {
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.topMargin: 1
            width: Math.max(0, parent.width - 48)
            height: 2
            radius: 1

            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Theme.alpha(Theme.primary, 0.45) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        Column {
            id: subColumn
            x: 6
            y: 6
            width: 196

            Repeater {
                model: subOpener.children

                delegate: MenuRow {
                    required property var modelData
                    width: subColumn.width
                    entry: modelData
                    onActivated: {
                        modelData.triggered();
                        root.closeMenu();
                    }
                }
            }
        }

    }
}
