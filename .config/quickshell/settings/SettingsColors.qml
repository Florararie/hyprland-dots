import QtQuick
import "../core"
import "../bar"

Column {
    id: page
    property var panel

    // Last Matugen source chosen in the dropdown, so a refresh of the
    // wallpaper list does not reset the choice.
    property string matugenSource: ""
    property string saveName: ""

    width: parent ? parent.width : 0
    spacing: 14

    readonly property var settings: panel ? panel.settings : null

    readonly property var themeOptions: {
        var list = [{ "value": "", "label": "Flory (default)" }];
        var themes = settings ? settings.themes : [];
        for (var i = 0; i < themes.length; i++) {
            list.push({ "value": themes[i].id,
                        "label": themes[i].name
                                 + (themes[i].hasPair ? "  ·  light + dark" : "") });
        }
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

    component Card: Rectangle {
        id: card

        property string title: ""
        default property alias content: body.data

        width: page.width
        implicitHeight: cardColumn.implicitHeight
        radius: 12
        color: Theme.alpha(Theme.surfaceContainer, 0.62)
        border.width: 1
        border.color: Theme.alpha(Theme.onSurface, 0.055)

        Column {
            id: cardColumn
            width: parent.width

            Item {
                width: parent.width
                height: 40

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 7
                    text: card.title.toUpperCase()
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.uiHeading
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.2
                }
            }

            Column {
                id: body
                width: parent.width
            }

            Item { width: 1; height: 6 }
        }
    }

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
    Card {
        title: "Theme"

        Item {
            width: parent.width
            height: themeNote.implicitHeight + 16

            Text {
                id: themeNote
                x: 14
                y: 2
                width: parent.width - 28
                text: "Themes are JSON colour files in quickshell/themes/. Any file "
                      + "with at least one Material colour key shows up here; "
                      + "malformed files are skipped."
                color: Theme.outlineVariant
                wrapMode: Text.Wrap
                font.family: Theme.fontFamily
                font.pixelSize: Theme.uiHint
                lineHeight: 1.35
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
                    labelSize: Theme.uiBody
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
            label: "Mode"
            description: "Which half of a paired theme is applied; single-palette "
                         + "themes look the same in both"

            Row {
                spacing: 6

                SettingsChoiceButton {
                    label: "Dark"
                    selected: page.settings && page.settings.themeMode === "dark"
                    onClicked: if (page.settings) page.settings.setThemeMode("dark")
                }

                SettingsChoiceButton {
                    label: "Light"
                    selected: page.settings && page.settings.themeMode === "light"
                    onClicked: if (page.settings) page.settings.setThemeMode("light")
                }
            }
        }

        SettingRow {
            width: parent.width
            label: "Save current palette"
            description: "Writes the colours on screen into the active mode; the "
                         + "other mode's palette is kept"

            Row {
                spacing: 6

                Rectangle {
                    width: 160
                    height: 32
                    radius: 8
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
                        font.pixelSize: Theme.uiBody
                        clip: true
                        selectByMouse: true
                        onTextChanged: page.saveName = text
                        onAccepted: saveButton.save()
                        Keys.onEscapePressed: function (event) {
                            saveInput.text = "";
                            page.panel.focusKeys();
                            event.accepted = true;
                        }

                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            visible: saveInput.text === ""
                            text: "Theme name"
                            color: Theme.outlineVariant
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.uiBody
                        }
                    }
                }

                BarButton {
                    id: saveButton
                    label: "Save"
                    horizontalPadding: 10
                    labelSize: Theme.uiBody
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
    }

    // Matugen -------------------------------------------------------------
    Card {
        title: "Matugen"

        Item {
            width: parent.width
            height: matugenNote.implicitHeight + 16

            Text {
                id: matugenNote
                x: 14
                y: 2
                width: parent.width - 28
                text: "Generate a palette from a wallpaper. Each monitor's current "
                      + "wallpaper is listed; dark and light variants replace "
                      + "themes/matugen.json and become the active theme."
                color: Theme.outlineVariant
                wrapMode: Text.Wrap
                font.family: Theme.fontFamily
                font.pixelSize: Theme.uiHint
                lineHeight: 1.35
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
                         : "Saves a dark and a light palette from the wallpaper"

            BarButton {
                label: page.settings && page.settings.matugenRunning
                       ? "Generating…" : "Generate"
                active: page.settings && page.settings.matugenRunning
                horizontalPadding: 12
                labelSize: Theme.uiBody
                enabled: page.settings && !page.settings.matugenRunning
                         && page.matugenWallpaper !== ""
                onClicked: {
                    if (page.settings)
                        page.settings.generateMatugen(page.matugenWallpaper,
                                                      page.settings.matugenScheme);
                }
            }
        }
    }

    // Individual colours --------------------------------------------------
    Card {
        title: "Palette"

        Item {
            width: parent.width
            height: paletteNote.implicitHeight + 16

            Text {
                id: paletteNote
                x: 14
                y: 2
                width: parent.width - 28
                text: "Click a swatch to open the colour window, or type a #rrggbb "
                      + "value. Changes preview live; Done keeps them, ✕ or Escape "
                      + "discards them."
                color: Theme.outlineVariant
                wrapMode: Text.Wrap
                font.family: Theme.fontFamily
                font.pixelSize: Theme.uiHint
                lineHeight: 1.35
            }
        }

        Repeater {
            model: panel.colorEntries

            delegate: SettingsColorRow {
                required property var modelData
                width: parent.width
                panel: page.panel
                colorKey: modelData.key
                colorLabel: modelData.label
            }
        }

        ThemeContrast {
            width: parent.width - 28
            x: 14
        }

        SettingRow {
            width: parent.width
            label: "Reset palette"
            description: "Drop the overrides and restore the active theme"

            BarButton {
                label: "Reset"
                horizontalPadding: 12
                labelSize: Theme.uiBody
                onClicked: panel.settings.resetColors()
            }
        }

        SettingRow {
            width: parent.width
            label: "Theme folder"
            description: page.settings ? page.settings.themesDirectory : ""
        }
    }

    // App window preview --------------------------------------------------
    Card {
        title: "App preview"

        Item {
            width: parent.width
            height: previewNote.implicitHeight + 16

            Text {
                id: previewNote
                x: 14
                y: 2
                width: parent.width - 28
                text: "How the live palette dresses a typical application window: "
                      + "chrome, sidebar, foreground and status tones. It updates "
                      + "as colours are edited and follows the Mode switch."
                color: Theme.outlineVariant
                wrapMode: Text.Wrap
                font.family: Theme.fontFamily
                font.pixelSize: Theme.uiHint
                lineHeight: 1.35
            }
        }

        ThemeAppPreview {
            width: parent.width
        }
    }
}
