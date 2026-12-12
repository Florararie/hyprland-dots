import QtQuick
import "../core/SettingsCatalog.js" as Catalog

// One settings row generated from a SettingsCatalog entry. The Loader picks
// the control named by entry.control, so pages never repeat label, bounds or
// choice lists.
SettingRow {
    id: row

    property var settings: null
    property var panel: null
    property var entry: null
    readonly property var secrets: panel ? panel.secrets : null

    width: parent ? parent.width : 0
    label: entry ? entry.label : ""
    description: entry && entry.description ? entry.description : ""
    visible: settings !== null && Catalog.isEntryVisible(entry, settings)

    // Deep links address a row by catalog key; the panel scrolls to whichever
    // row registered last for that key.
    function register() {
        if (panel && entry && entry.key)
            panel.registerRow(entry.key, row);
    }

    Component.onCompleted: register()
    onPanelChanged: register()
    onEntryChanged: register()
    Component.onDestruction: {
        if (panel && entry && entry.key)
            panel.unregisterRow(entry.key, row);
    }

    Loader {
        id: loader
        sourceComponent: row.controlComponent()

        // The first page loads before SettingsPanel hands itself to the page,
        // so these must stay live bindings instead of one-time assignments.
        onLoaded: {
            item.settings = Qt.binding(function () { return row.settings; });
            item.entry = Qt.binding(function () { return row.entry; });
            if (item.secrets !== undefined)
                item.secrets = Qt.binding(function () { return row.secrets; });
            if (item.settingsPanel !== undefined)
                item.settingsPanel = Qt.binding(function () { return row.panel; });
        }
    }

    function controlComponent() {
        if (!entry)
            return null;
        switch (entry.control) {
        case "toggle": return toggleControl;
        case "stepper": return stepperControl;
        case "percent": return percentControl;
        case "choice": return choiceControl;
        case "text": return textControl;
        case "select": return selectControl;
        }
        return null;
    }

    Component { id: toggleControl; SettingsCatalogToggle { } }
    Component { id: stepperControl; SettingsCatalogStepper { } }
    Component { id: percentControl; SettingsCatalogPercent { } }
    Component { id: choiceControl; SettingsCatalogChoice { } }
    Component { id: textControl; SettingsCatalogText { } }
    Component { id: selectControl; SettingsCatalogSelect { } }
}
