import QtQuick
import "../core/ColorMath.js" as ColorMath
import "../core"

Rectangle {
    id: picker
    property var panel
    property string colorKey: ""
    property color sourceColor: "black"
    property real hue: 0
    property real sat: 0
    property real val: 1
    property bool dragging: false
    // Draft state while the window is open. Nothing is written to
    // settings.json until commit(), which runs when the window closes.
    property string initialColor: "#000000"
    property bool hadOverride: false
    property string initialOverride: ""
    property bool dirty: false

    readonly property string liveColor: ColorMath.hsvToHex(hue, sat, val)

    height: 240
    radius: 10
    color: Theme.alpha(Theme.onSurface, 0.025)
    border.width: 1
    border.color: Theme.alpha(Theme.onSurface, 0.07)

    function syncFromColor() {
        var hsv = ColorMath.hexToHsv(String(picker.sourceColor));
        picker.hue = hsv[0];
        picker.sat = hsv[1];
        picker.val = hsv[2];
    }

    function openFor(key) {
        picker.initialColor = panel.settings.colorValue(key);
        picker.hadOverride = panel.settings.theme
                             && panel.settings.theme[key] !== undefined;
        picker.initialOverride = picker.hadOverride
                                 ? String(panel.settings.theme[key]) : "";
        picker.dirty = false;
        var hsv = ColorMath.hexToHsv(picker.initialColor);
        picker.hue = hsv[0];
        picker.sat = hsv[1];
        picker.val = hsv[2];
    }

    // Rebuild the original palette state without touching disk: the
    // starting colour when it was overridden, or no override at all.
    function restoreInitial() {
        if (picker.hadOverride)
            panel.settings.previewColor(picker.colorKey,
                                        picker.initialOverride);
        else
            panel.settings.previewClearColor(picker.colorKey);
        picker.dirty = false;
    }

    function preview() {
        var hex = ColorMath.hsvToHex(picker.hue, picker.sat, picker.val);
        picker.dirty = hex.toLowerCase()
                       !== picker.initialColor.toString().toLowerCase();
        if (picker.dirty)
            panel.settings.previewColor(picker.colorKey, hex);
        else
            picker.restoreInitial();
    }

    function commit() {
        if (!picker.colorKey || !picker.dirty)
            return;
        panel.settings.setColor(picker.colorKey, picker.liveColor);
        picker.dirty = false;
    }

    // Drop an unconfirmed live preview and return to the palette state the
    // picker opened with.
    function cancel() {
        if (!picker.colorKey)
            return;
        picker.restoreInitial();
        picker.syncFromColor();
        if (hexField)
            hexField.text = picker.liveColor;
    }

    // Accept a #rrggbb value typed into the picker itself. Partial input is
    // ignored so the preview does not flicker while typing.
    function applyHex(value) {
        var hex = String(value).trim();
        if (hex.charAt(0) !== "#")
            hex = "#" + hex;
        if (!/^#[0-9a-fA-F]{6}$/.test(hex)) {
            if (hexField && !hexField.activeFocus)
                hexField.text = picker.liveColor;
            return false;
        }
        var hsv = ColorMath.hexToHsv(hex.toLowerCase());
        picker.hue = hsv[0];
        picker.sat = hsv[1];
        picker.val = hsv[2];
        picker.preview();
        return true;
    }

    function updateSv(px, py) {
        picker.sat = Theme.clamp(px / Math.max(1, sv.width), 0, 1);
        picker.val = 1 - Theme.clamp(py / Math.max(1, sv.height), 0, 1);
        picker.preview();
    }

    function updateHue(px) {
        picker.hue = Theme.clamp(px / Math.max(1, hueBar.width), 0, 1) * 360;
        picker.preview();
    }

    Component.onCompleted: if (picker.colorKey !== "") openFor(picker.colorKey)
    onColorKeyChanged: if (picker.colorKey !== "") openFor(picker.colorKey)

    // Keep the picker in step with hex edits made outside it, but never
    // fight the pointer or a live preview.
    onSourceColorChanged: if (!picker.dragging && !picker.dirty)
                              picker.syncFromColor()

    Item {
        id: sv
        x: 16
        y: 16
        width: picker.width - 32
        height: 118

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: Qt.hsva(picker.hue / 360, 1, 1, 1)
        }

        Rectangle {
            anchors.fill: parent
            radius: 6
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#ffffffff" }
                GradientStop { position: 1.0; color: "#00ffffff" }
            }
        }

        Rectangle {
            anchors.fill: parent
            radius: 6
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: "#00000000" }
                GradientStop { position: 1.0; color: "#ff000000" }
            }
        }

        Rectangle {
            x: picker.sat * sv.width - width / 2
            y: (1 - picker.val) * sv.height - height / 2
            width: 12
            height: 12
            radius: 6
            color: "transparent"
            border.width: 2
            border.color: "#ffffff"
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.CrossCursor
            onPressed: function (mouse) {
                picker.dragging = true;
                picker.updateSv(mouse.x, mouse.y);
            }
            onPositionChanged: function (mouse) {
                if (pressed)
                    picker.updateSv(mouse.x, mouse.y);
            }
            onReleased: {
                picker.dragging = false;
                picker.preview();
            }
            onCanceled: {
                picker.dragging = false;
                picker.restoreInitial();
                picker.syncFromColor();
            }
        }
    }

    Item {
        id: hueBar
        x: 16
        y: sv.y + sv.height + 18
        width: picker.width - 32
        height: 12

        Rectangle {
            anchors.fill: parent
            radius: 6
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#ff0000" }
                GradientStop { position: 0.167; color: "#ffff00" }
                GradientStop { position: 0.333; color: "#00ff00" }
                GradientStop { position: 0.5; color: "#00ffff" }
                GradientStop { position: 0.667; color: "#0000ff" }
                GradientStop { position: 0.833; color: "#ff00ff" }
                GradientStop { position: 1.0; color: "#ff0000" }
            }
        }

        Rectangle {
            x: picker.hue / 360 * hueBar.width - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 14
            height: 18
            radius: 4
            color: "transparent"
            border.width: 2
            border.color: "#ffffff"
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.SizeHorCursor
            onPressed: function (mouse) {
                picker.dragging = true;
                picker.updateHue(mouse.x);
            }
            onPositionChanged: function (mouse) {
                if (pressed)
                    picker.updateHue(mouse.x);
            }
            onReleased: {
                picker.dragging = false;
                picker.preview();
            }
            onCanceled: {
                picker.dragging = false;
                picker.restoreInitial();
                picker.syncFromColor();
            }
        }
    }

    Item {
        x: 16
        y: hueBar.y + hueBar.height + 20
        width: picker.width - 32
        height: 26

        Rectangle {
            id: preview
            anchors.verticalCenter: parent.verticalCenter
            width: 24
            height: 24
            radius: 6
            color: picker.liveColor
            border.width: 1
            border.color: Theme.alpha(Theme.onSurface, 0.25)
        }

        Rectangle {
            anchors.left: preview.right
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 100
            height: 26
            radius: 6
            color: Theme.alpha(Theme.onSurface, 0.035)
            border.width: 1
            border.color: hexField.activeFocus
                          ? Theme.alpha(Theme.primary, 0.4)
                          : Theme.alpha(Theme.onSurface, 0.08)

            TextInput {
                id: hexField
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                verticalAlignment: TextInput.AlignVCenter
                text: picker.liveColor
                color: Theme.onSurface
                selectionColor: Theme.secondary
                selectedTextColor: Theme.background
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                selectByMouse: true
                clip: true

                onAccepted: picker.applyHex(text)
                onActiveFocusChanged: {
                    if (activeFocus) {
                        selectAll();
                    } else {
                        if (!picker.applyHex(text))
                            text = picker.liveColor;
                    }
                }
                Keys.onEscapePressed: panel.cancelPicker()
            }
        }

        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: hexField.activeFocus ? "type a hex code" : "drag to adjust"
            color: Theme.outlineVariant
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
        }
    }

    // Keep the typed field in step with dragging unless the user is
    // editing it right now.
    onLiveColorChanged: if (hexField && !hexField.activeFocus)
                            hexField.text = picker.liveColor
}
