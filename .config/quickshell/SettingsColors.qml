import QtQuick

Column {
    id: page
    property var panel

    // Last Matugen source chosen in the dropdown, so a refresh of the
    // wallpaper list does not reset the choice.
    property string matugenSource: ""
    property string saveName: ""

    width: parent ? parent.width : 0
    spacing: 2

    readonly property var settings: panel ? panel.settings : null

    readonly property var themeOptions: {
        var list = [{ "value": "", "label": "Flory (default)" }];
        var themes = settings ? settings.themes : [];
        for (var i = 0; i < themes.length; i++)
            list.push({ "value": themes[i].id, "label": themes[i].name });
        return list;
    }

    readonly property var wallpaperOptions: {
        var list = [];
        var sources = settings ? settings.wallpaperSources : [];
        for (var i = 0; i < sources.length; i++)
            list.push({ "value": sources[i].path,
                        "label": settings.wallpaperLabel(sources[i]) });
        return list;
    }

    readonly property string matugenWallpaper: {
        if (matugenSource !== "")
            return matugenSource;
        return settings && settings.wallpaperSources.length > 0
               ? settings.wallpaperSources[0].path : "";
    }

    readonly property var schemeOptions: [
        { "value": "scheme-tonal-spot", "label": "Tonal spot" },
        { "value": "scheme-content", "label": "Content" },
        { "value": "scheme-expressive", "label": "Expressive" },
        { "value": "scheme-fidelity", "label": "Fidelity" },
        { "value": "scheme-vibrant", "label": "Vibrant" },
        { "value": "scheme-neutral", "label": "Neutral" },
        { "value": "scheme-monochrome", "label": "Monochrome" },
        { "value": "scheme-rainbow", "label": "Rainbow" },
        { "value": "scheme-fruit-salad", "label": "Fruit salad" },
        { "value": "scheme-smart", "label": "Smart" }
    ]

    // Picking up new files should not need a shell restart.
    Connections {
        target: page.panel
        function onVisibleChanged() {
            if (page.panel.visible && page.settings) {
                page.settings.refreshThemes();
                page.settings.refreshWallpapers();
            }
        }
    }

    // Themes -------------------------------------------------------------
    SettingsSectionTitle { title: "THEME" }

    Item {
        width: parent.width
        height: themeNote.implicitHeight + 6

        Text {
            id: themeNote
            width: parent.width
            text: "Themes are JSON colour files in quickshell/themes/. "
                  + "Any file with at least one Material colour key shows up "
                  + "here; malformed files are skipped. Name a new theme with "
                  + "the save button below, then reload if you added files by hand."
            color: Theme.outlineVariant
            wrapMode: Text.Wrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            lineHeight: 1.3
        }
    }

    SettingRow {
        width: parent.width
        label: "Active theme"
        description: page.settings && page.settings.themeStatus !== ""
                     ? page.settings.themeStatus
                     : "Selecting a theme replaces manual colour overrides"

        Row {
            spacing: 6

            SettingsSelect {
                panel: page.panel
                options: page.themeOptions
                value: page.settings ? page.settings.themeName : ""
                placeholder: "Flory (default)"
                emptyText: "No theme files"
                onSelected: function (value) {
                    if (page.settings)
                        page.settings.selectTheme(value);
                }
            }

            BarButton {
                label: "Reload"
                horizontalPadding: 9
                labelSize: Theme.fontXs
                onClicked: {
                    if (page.settings) {
                        page.settings.refreshThemes();
                        page.settings.themeStatus = "";
                    }
                }
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Save current palette"
        description: "Writes the colours on screen to a theme file"

        Row {
            spacing: 6

            Rectangle {
                width: 148
                height: 26
                radius: 6
                color: Theme.alpha(Theme.onSurface, 0.035)
                border.width: 1
                border.color: saveInput.activeFocus
                              ? Theme.alpha(Theme.primary, 0.45)
                              : Theme.alpha(Theme.onSurface, 0.09)

                TextInput {
                    id: saveInput
                    anchors.fill: parent
                    anchors.leftMargin: 9
                    anchors.rightMargin: 9
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.onSurface
                    selectionColor: Theme.secondary
                    selectedTextColor: Theme.background
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontXs
                    clip: true
                    selectByMouse: true
                    onTextChanged: page.saveName = text
                    onAccepted: saveButton.save()
                    Keys.onEscapePressed: page.panel.close()

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        visible: saveInput.text === ""
                        text: "Theme name"
                        color: Theme.outlineVariant
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontXs
                    }
                }
            }

            BarButton {
                id: saveButton
                label: "Save"
                horizontalPadding: 10
                labelSize: Theme.fontXs
                dimmed: page.saveName === ""
                onClicked: save()

                function save() {
                    if (page.saveName.trim() === "" || !page.settings)
                        return;
                    page.settings.saveThemeAs(page.saveName);
                    saveInput.text = "";
                    page.saveName = "";
                }
            }
        }
    }

    SettingsDivider { }

    // Matugen -------------------------------------------------------------
    SettingsSectionTitle { title: "MATUGEN" }

    Item {
        width: parent.width
        height: matugenNote.implicitHeight + 6

        Text {
            id: matugenNote
            width: parent.width
            text: "Generate a palette from a wallpaper with matugen. "
                  + "Each monitor's current wallpaper is listed, so a "
                  + "multi-monitor setup can pick which one to sample. The "
                  + "result replaces themes/matugen.json and becomes the "
                  + "active theme."
            color: Theme.outlineVariant
            wrapMode: Text.Wrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            lineHeight: 1.3
        }
    }

    SettingRow {
        width: parent.width
        label: "Wallpaper"
        description: page.settings && page.settings.wallpaperSources.length === 0
                     ? "No hyprpaper wallpaper reported; set one first"
                     : "Source image to sample"

        SettingsSelect {
            panel: page.panel
            width: 168
            options: page.wallpaperOptions
            value: page.matugenWallpaper
            placeholder: "No wallpaper"
            emptyText: "No wallpaper"
            onSelected: function (value) { page.matugenSource = value; }
        }
    }

    SettingRow {
        width: parent.width
        label: "Scheme"
        description: "Matugen colour scheme type"

        SettingsSelect {
            panel: page.panel
            width: 168
            options: page.schemeOptions
            value: page.settings ? page.settings.matugenScheme : "scheme-tonal-spot"
            onSelected: function (value) {
                if (page.settings) {
                    page.settings.matugenScheme = value;
                    page.settings.save();
                }
            }
        }
    }

    SettingRow {
        width: parent.width
        label: "Apply wallpaper colours"
        description: page.settings && page.settings.matugenStatus !== ""
                     ? page.settings.matugenStatus
                     : "Runs matugen in dark mode and saves the result"

        BarButton {
            label: page.settings && page.settings.matugenRunning
                   ? "Generating…" : "Generate"
            active: page.settings && page.settings.matugenRunning
            horizontalPadding: 12
            labelSize: Theme.fontXs
            enabled: page.settings && !page.settings.matugenRunning
                     && page.matugenWallpaper !== ""
            onClicked: {
                if (page.settings)
                    page.settings.generateMatugen(page.matugenWallpaper,
                                                  page.settings.matugenScheme);
            }
        }
    }

    SettingsDivider { }

    // Individual colours --------------------------------------------------
    SettingsSectionTitle { title: "PALETTE" }

    Item {
        width: parent.width
        height: paletteNote.implicitHeight + 6

        Text {
            id: paletteNote
            width: parent.width
            text: "Click a swatch to open the colour window, or "
                  + "type a #rrggbb value. Changes preview live and are "
                  + "stored as overrides on top of the active theme; "
                  + "Done keeps the change, ✕ or Escape discards it."
            color: Theme.outlineVariant
            wrapMode: Text.Wrap
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontXs
            lineHeight: 1.3
        }
    }

    Repeater {
        model: panel.colorEntries

        delegate: ColorRow {
            required property var modelData
            panel: page.panel
            colorKey: modelData.key
            colorLabel: modelData.label
        }
    }

    Item { width: 1; height: 8 }

    SettingRow {
        width: parent.width
        label: "Reset palette"
        description: "Drop the overrides and restore the active theme"
        BarButton {
            label: "Reset"
            horizontalPadding: 12
            labelSize: Theme.fontXs
            onClicked: panel.settings.resetColors()
        }
    }

    SettingRow {
        width: parent.width
        label: "Theme folder"
        description: page.settings ? page.settings.themesDirectory : ""
    }

    component ColorRow: Rectangle {
        id: colorRow
        property var panel
        property string colorKey: ""
        property string colorLabel: ""
        readonly property color currentColor: panel.settings.colorValue(colorKey)
        // Only a real deviation from the active theme counts as an override;
        // an entry equal to the theme colour is still "not modified".
        readonly property bool overridden: {
            if (!panel.settings.theme)
                return false;
            var value = panel.settings.theme[colorKey];
            if (typeof value !== "string")
                return false;
            return value.toLowerCase()
                   !== String(panel.settings.baseColor(colorKey)).toLowerCase();
        }
        readonly property bool pickerOpen: panel.pickerKey === colorKey

        width: parent ? parent.width : 0
        height: 34
        radius: 7
        color: colorHover.hovered || pickerOpen
               ? Theme.alpha(Theme.onSurface, 0.04)
               : "transparent"

        HoverHandler { id: colorHover }

        onCurrentColorChanged: {
            if (!hexInput.activeFocus)
                hexInput.text = currentColor.toString();
        }

        Rectangle {
            id: swatch
            anchors.left: parent.left
            anchors.leftMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            height: 20
            radius: 5
            color: colorRow.currentColor
            border.width: colorRow.pickerOpen ? 2 : 1
            border.color: colorRow.pickerOpen ? Theme.primary
                                              : Theme.alpha(Theme.onSurface, 0.25)

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (colorRow.pickerOpen)
                        panel.cancelPicker();
                    else
                        panel.openPicker(colorRow.colorKey);
                }
            }
        }

        Text {
            anchors.left: swatch.right
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: colorRow.colorLabel
            color: Theme.onSurface
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSm
        }

        BarButton {
            id: resetButton
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            visible: colorRow.overridden
            label: "Reset"
            horizontalPadding: 8
            labelSize: Theme.fontXs
            onClicked: panel.settings.clearColor(colorRow.colorKey)
        }

        Rectangle {
            anchors.right: resetButton.visible ? resetButton.left : parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            width: 84
            height: 24
            radius: 6
            color: Theme.alpha(Theme.onSurface, 0.035)
            border.width: 1
            border.color: hexInput.activeFocus
                          ? Theme.alpha(Theme.primary, 0.4)
                          : Theme.alpha(Theme.onSurface, 0.08)

            TextInput {
                id: hexInput
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                verticalAlignment: TextInput.AlignVCenter
                text: colorRow.currentColor.toString()
                color: Theme.onSurface
                selectionColor: Theme.secondary
                selectedTextColor: Theme.background
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontXs
                clip: true
                selectByMouse: true
                onAccepted: commit()
                onEditingFinished: commit()
                Keys.onEscapePressed: panel.close()

                function commit() {
                    if (panel.settings.isHexColor(text)) {
                        panel.settings.setColor(colorRow.colorKey, text);
                    } else {
                        text = colorRow.currentColor.toString();
                    }
                }
            }
        }
    }
}
