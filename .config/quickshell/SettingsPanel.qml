import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "ColorMath.js" as ColorMath

PanelWindow {
    id: panel

    required property SettingsStore settings
    required property ShellState state

    property string page: "appearance"
    // Colour key whose picker is expanded, empty when all rows are collapsed.
    property string pickerKey: ""

    // Dropdown state. SettingsSelect asks the panel to draw its list here,
    // above the card, so it cannot end up under the page content and an
    // outside click dismisses only the list.
    property var selectItem: null
    property var selectOptions: []
    property real selectX: 0
    property real selectY: 0
    property real selectWidth: 190
    property real selectHeight: 34

    // Palette rows follow the Material 3 keys in Theme, so the picker, theme
    // files and Matugen output all speak the same names.
    readonly property var colorEntries: {
        var entries = [];
        for (var i = 0; i < Theme.colorKeys.length; i++) {
            var key = Theme.colorKeys[i];
            entries.push({ "key": key, "label": Theme.colorLabels[key] });
        }
        return entries;
    }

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
    visible: state.settingsOpen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    focusable: true
    aboveWindows: true

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-settings"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function close() {
        panel.state.settingsOpen = false;
    }

    function colorLabel(key) {
        for (var i = 0; i < colorEntries.length; i++) {
            if (colorEntries[i].key === key)
                return colorEntries[i].label;
        }
        return key;
    }

    function openSelect(item) {
        if (!item || item.options.length === 0)
            return;
        cancelPicker();
        selectItem = item;
        selectOptions = item.options;
        selectWidth = Math.max(item.width, 190);
        selectHeight = Math.min(item.options.length, 9) * 24 + 10;

        var point = item.mapToItem(selectOverlay, 0, item.height + 4);
        selectX = Math.min(Math.max(8, point.x + item.width - selectWidth),
                           panel.width - selectWidth - 8);
        selectY = point.y;
        // Flip above the control when the list would leave the screen.
        if (selectY + selectHeight > panel.height - 8) {
            var above = item.mapToItem(selectOverlay, 0, 0).y;
            selectY = Math.max(8, above - selectHeight - 4);
        }
    }

    function chooseSelect(value) {
        var item = selectItem;
        closeSelect();
        if (item)
            item.choose(value);
    }

    function closeSelect() {
        selectItem = null;
        selectOptions = [];
    }

    function openPicker(key) {
        if (pickerKey !== "" && pickerKey !== key)
            cancelPicker();
        pickerKey = key;
    }

    // Leaving the colour window without pressing Done drops the live preview
    // and restores whatever the palette held before it opened.
    function cancelPicker() {
        if (pickerKey === "")
            return;
        if (colorPopup)
            colorPopup.cancel();
        pickerKey = "";
        if (keyCatcher)
            keyCatcher.forceActiveFocus();
    }

    // Done is the explicit confirmation: the previewed colour is kept.
    function applyPicker() {
        if (pickerKey === "")
            return;
        if (colorPopup)
            colorPopup.commit();
        pickerKey = "";
        if (keyCatcher)
            keyCatcher.forceActiveFocus();
    }

    onPageChanged: {
        cancelPicker();
        closeSelect();
        if (scroller)
            scroller.contentY = 0;
    }

    onVisibleChanged: if (!visible) {
        cancelPicker();
        closeSelect();
    }

    Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: {
            if (panel.selectItem !== null)
                panel.closeSelect();
            else if (panel.pickerKey !== "")
                panel.cancelPicker();
            else
                panel.close();
        }
    }

    MenuBackdrop {
        anchors.fill: parent
        settings: panel.settings
        dimColor: Theme.alpha("#000000", 0.48)
        onDismissed: panel.close()
    }

    Rectangle {
        id: card
        width: Math.min(900, panel.width - 80)
        height: Math.min(724, panel.height - 80)
        anchors.centerIn: parent
        radius: 20
        color: Theme.alpha(Theme.background, 0.99)
        border.width: 1
        border.color: Theme.alpha(Theme.primary, 0.32)

        opacity: panel.visible ? 1 : 0
        scale: panel.visible ? 1 : 0.975
        Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }
        Behavior on scale {
            NumberAnimation {
                duration: Theme.animNormal
                easing.type: Easing.OutCubic
            }
        }

        Rectangle {
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.topMargin: 1
            width: Math.max(0, parent.width - 96)
            height: 2
            radius: 1

            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Theme.alpha(Theme.primary, 0.7) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        // Title ----------------------------------------------------------
        Item {
            id: header
            anchors.top: parent.top
            anchors.topMargin: 20
            anchors.left: parent.left
            anchors.leftMargin: 24
            anchors.right: parent.right
            anchors.rightMargin: 24
            height: 34

            Text {
                anchors.left: parent.left
                anchors.top: parent.top
                text: "Settings"
                color: Theme.onSurface
                font.family: Theme.fontFamily
                font.pixelSize: 17
                font.weight: Font.DemiBold
            }

            Text {
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                text: "Flory shell · saved automatically to settings.json"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }

            BarButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                label: "✕"
                labelSize: 12
                horizontalPadding: 9
                onClicked: panel.close()
            }
        }

        // Sidebar --------------------------------------------------------
        Column {
            id: sidebar
            anchors.top: header.bottom
            anchors.topMargin: 20
            anchors.left: parent.left
            anchors.leftMargin: 24
            anchors.bottom: footer.top
            anchors.bottomMargin: 16
            width: 174
            spacing: 3

            SettingsNavItem {
                panel: panel
                glyph: "\uf1fc"
                label: "Appearance"
                value: "appearance"
            }

            SettingsNavItem {
                panel: panel
                glyph: "\uf1fc"
                label: "Colors"
                value: "colors"
            }

            SettingsNavItem {
                panel: panel
                glyph: "\uf00a"
                label: "Bar layout"
                value: "layout"
            }

            SettingsNavItem {
                panel: panel
                glyph: "\uf013"
                label: "Behaviour"
                value: "behaviour"
            }

            SettingsNavItem {
                panel: panel
                glyph: "\uf021"
                label: "Updates"
                value: "updates"
            }

            Item { width: 1; height: 8 }

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.alpha(Theme.onSurface, 0.06)
            }

            Text {
                width: parent.width
                text: "Quickshell · Hyprland\nSettings save to settings.json"
                color: Theme.outlineVariant
                wrapMode: Text.Wrap
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                lineHeight: 1.35
                topPadding: 8
            }
        }

        Rectangle {
            id: sidebarLine
            anchors.left: sidebar.right
            anchors.leftMargin: 16
            anchors.top: sidebar.top
            anchors.bottom: sidebar.bottom
            width: 1
            color: Theme.alpha(Theme.onSurface, 0.06)
        }

        // Content --------------------------------------------------------
        Flickable {
            id: scroller
            anchors.top: header.bottom
            anchors.topMargin: 20
            anchors.left: sidebarLine.right
            anchors.leftMargin: 20
            anchors.right: parent.right
            anchors.rightMargin: 14
            anchors.bottom: footer.top
            anchors.bottomMargin: 14
            clip: true
            contentWidth: width
            contentHeight: settingsColumn.implicitHeight + 10
            boundsBehavior: Flickable.StopAtBounds
            // Wheel scrolling only. Click-dragging is reserved for the layout
            // editor; otherwise a drag scrolls the page instead of a module.
            interactive: false

            Column {
                id: settingsColumn
                width: scroller.width - 10
                spacing: 2

                SettingsAppearance {
                    width: parent.width
                    panel: panel
                    visible: panel.page === "appearance"
                }

                SettingsColors {
                    width: parent.width
                    panel: panel
                    visible: panel.page === "colors"
                }

                SettingsBarLayout {
                    width: parent.width
                    panel: panel
                    visible: panel.page === "layout"
                }

                SettingsBehaviour {
                    width: parent.width
                    panel: panel
                    visible: panel.page === "behaviour"
                }

                SettingsUpdates {
                    width: parent.width
                    panel: panel
                    visible: panel.page === "updates"
                }
            }
        }

        // Footer ---------------------------------------------------------
        Item {
            id: footer
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            anchors.left: sidebarLine.right
            anchors.leftMargin: 20
            anchors.right: parent.right
            anchors.rightMargin: 24
            height: 28

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Changes are applied live and saved instantly"
                color: Theme.outlineVariant
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                BarButton {
                    label: "Reset everything"
                    horizontalPadding: 9
                    labelSize: Theme.fontXs
                    onClicked: panel.settings.reset()
                }

                BarButton {
                    label: "Done"
                    active: true
                    horizontalPadding: 12
                    labelSize: Theme.fontXs
                    onClicked: panel.close()
                }
            }
        }

        // Scrollbar ------------------------------------------------------
        Item {
            id: scrollbar
            anchors.top: scroller.top
            anchors.bottom: scroller.bottom
            anchors.right: parent.right
            anchors.rightMargin: 1
            width: 12
            visible: scroller.contentHeight > scroller.height + 1

            readonly property real maxScroll: Math.max(0, scroller.contentHeight
                                                       - scroller.height)

            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 4
                radius: 2
                color: Theme.alpha(Theme.onSurface, 0.05)
            }

            Rectangle {
                id: thumb
                anchors.right: parent.right
                anchors.rightMargin: 4
                width: 4
                radius: 2
                height: Math.max(24, scrollbar.height * scrollbar.height
                                     / Math.max(1, scroller.contentHeight))
                y: (scrollbar.height - height)
                   * scroller.contentY
                   / Math.max(1, scrollbar.maxScroll)
                color: Theme.alpha(Theme.onSurface, dragArea.pressed ? 0.4 : 0.22)

                Behavior on color { ColorAnimation { duration: Theme.animFast } }
            }

            MouseArea {
                id: dragArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                preventStealing: true

                property real grabOffset: 0

                onPressed: function (mouse) {
                    var maxY = Math.max(0, scrollbar.height - thumb.height);
                    var local = Math.max(0, Math.min(thumb.height, mouse.y - thumb.y));
                    // A press away from the thumb grabs it by its centre
                    // instead of jumping the content by a thumb-length.
                    if (mouse.y < thumb.y || mouse.y > thumb.y + thumb.height)
                        local = thumb.height / 2;
                    grabOffset = local;
                    dragTo(mouse.y);
                }

                onPositionChanged: function (mouse) {
                    if (pressed)
                        dragTo(mouse.y);
                }

                onWheel: function (wheel) {
                    var next = scroller.contentY - wheel.angleDelta.y / 2;
                    scroller.contentY = Theme.clamp(next, 0, scrollbar.maxScroll);
                    wheel.accepted = true;
                }

                function dragTo(mouseY) {
                    var maxY = Math.max(0, scrollbar.height - thumb.height);
                    if (maxY <= 0 || scrollbar.maxScroll <= 0)
                        return;
                    var target = Math.max(0, Math.min(maxY, mouseY - grabOffset));
                    scroller.contentY = target / maxY * scrollbar.maxScroll;
                }
            }
        }

        // Wheel scrolling ------------------------------------------------
        // The scroller is not interactive so dragging never scrolls it. A
        // WheelHandler inside a Flickable gets attached to its content item
        // and can be swallowed by the content, so the wheel is read from an
        // overlay instead. NoButton keeps clicks and hover passing through.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            hoverEnabled: false

            onWheel: function (wheel) {
                // While a dropdown is open the wheel belongs to its list;
                // scrolling the page behind it as well made the list jump
                // away from the pointer.
                if (panel.selectItem !== null) {
                    wheel.accepted = true;
                    return;
                }
                var point = mapToItem(scroller, wheel.x, wheel.y);
                if (point.x < 0 || point.y < 0
                        || point.x > scroller.width || point.y > scroller.height)
                    return;
                var next = scroller.contentY - wheel.angleDelta.y / 2;
                scroller.contentY = Theme.clamp(next, 0,
                                                Math.max(0, scroller.contentHeight
                                                            - scroller.height));
            }
        }
    }

    // Dropdown overlay ----------------------------------------------------
    // SettingsSelect hands its options here; drawing the list above the card
    // keeps it readable and stops an outside click from closing the whole
    // settings window.
    Item {
        id: selectOverlay
        anchors.fill: parent
        visible: panel.selectItem !== null
        z: 30

        MouseArea {
            anchors.fill: parent
            onClicked: panel.closeSelect()
        }

        Rectangle {
            x: panel.selectX
            y: panel.selectY
            width: panel.selectWidth
            height: panel.selectHeight
            radius: 8
            color: Theme.alpha(Theme.surfaceContainer, 0.99)
            border.width: 1
            border.color: Theme.alpha(Theme.primary, 0.3)

            MouseArea {
                anchors.fill: parent
                onClicked: {}
            }

            ListView {
                anchors.fill: parent
                anchors.margins: 5
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: panel.selectOptions

                delegate: Rectangle {
                    id: row
                    required property var modelData

                    readonly property string rowValue: typeof modelData === "string"
                                                      ? modelData
                                                      : String(modelData.value)
                    readonly property string rowLabel: typeof modelData === "string"
                                                       ? modelData
                                                       : String(modelData.label)
                    readonly property bool current: panel.selectItem !== null
                                                    && String(panel.selectItem.value)
                                                       === rowValue

                    width: ListView.view.width
                    height: 24
                    radius: 5
                    color: rowTouch.containsMouse || current
                           ? Theme.alpha(Theme.primary, current ? 0.16 : 0.07)
                           : "transparent"

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        verticalAlignment: Text.AlignVCenter
                        text: row.rowLabel
                        color: row.current ? Theme.primary : Theme.onSurface
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }

                    MouseArea {
                        id: rowTouch
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: panel.chooseSelect(row.rowValue)
                    }
                }
            }
        }
    }

    // Colour window ------------------------------------------------------
    // A separate floating surface above the settings card. The page behind it
    // is dimmed; the colour previews live and is kept only when Done is
    // pressed. ✕, an outside click or Escape discard the preview.
    Rectangle {
        id: pickerOverlay
        anchors.fill: parent
        visible: panel.pickerKey !== ""
        color: Theme.alpha("#000000", 0.42)

        MouseArea {
            anchors.fill: parent
            onClicked: panel.cancelPicker()
        }

        Rectangle {
            id: pickerCard
            width: 404
            height: pickerColumn.implicitHeight + 40
            anchors.centerIn: parent
            radius: 16
            color: Theme.alpha(Theme.background, 0.995)
            border.width: 1
            border.color: Theme.alpha(Theme.primary, 0.35)

            opacity: pickerOverlay.visible ? 1 : 0
            scale: pickerOverlay.visible ? 1 : 0.96
            Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
            Behavior on scale {
                NumberAnimation {
                    duration: Theme.animFast
                    easing.type: Easing.OutCubic
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {}
            }

            Column {
                id: pickerColumn
                x: 20
                y: 20
                width: parent.width - 40
                spacing: 12

                Item {
                    width: parent.width
                    height: 24

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: panel.colorLabel(panel.pickerKey)
                        color: Theme.onSurface
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSm
                        font.weight: Font.DemiBold
                    }

                    BarButton {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        label: "✕"
                        labelSize: 11
                        horizontalPadding: 7
                        onClicked: panel.cancelPicker()
                    }
                }

                SettingsColorPicker {
                    panel: panel
                    id: colorPopup
                    width: parent.width
                    colorKey: panel.pickerKey
                    sourceColor: panel.pickerKey !== ""
                                  ? panel.settings.colorValue(panel.pickerKey)
                                  : "black"
                }

                Item {
                    width: parent.width
                    height: 28

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Live preview · press Done to keep"
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }

                    BarButton {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        label: "Done"
                        horizontalPadding: 12
                        labelSize: Theme.fontXs
                        onClicked: panel.applyPicker()
                    }
                }
            }
        }
    }

}
