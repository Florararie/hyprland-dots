import QtQuick
import Quickshell
import Quickshell.Io
import "../core"

// Generic page body: the catalog sections for the current page, plus the one
// hand-written row (calendar region) that needs a runtime country list.
Column {
    id: page

    property var panel
    // Follows the window's page so switching between generic pages reuses this
    // item without keeping the previous page's rows.
    readonly property string pageId: page.panel ? page.panel.page : ""

    width: parent ? parent.width : 0
    spacing: 14

    SettingsCatalogRows {
        width: page.width
        settings: page.panel ? page.panel.settings : null
        panel: page.panel
        pageId: page.pageId
    }

    // Structured per-app notification rules; the catalog rows above keep the
    // blocklist, legacy text rules and quiet hours.
    NotificationRulesEditor {
        width: page.width
        visible: page.pageId === "notifications"
        settings: page.panel ? page.panel.settings : null
        panel: page.panel
        service: page.panel ? page.panel.notificationService : null
    }

    // Calendar ------------------------------------------------------------
    Rectangle {
        width: page.width
        height: calendarColumn.implicitHeight
        visible: page.pageId === "weather"
        radius: 12
        color: Theme.alpha(Theme.surfaceContainer, 0.62)
        border.width: 1
        border.color: Theme.alpha(Theme.onSurface, 0.055)

        Column {
            id: calendarColumn
            width: parent.width

            Item {
                width: parent.width
                height: 40

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 7
                    text: "CALENDAR"
                    color: Theme.primary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.uiHeading
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.2
                }
            }

            SettingRow {
                width: parent.width
                label: "Holiday region"
                description: "Public holidays shown in the calendar; Auto follows the system locale"

                SettingsSelect {
                    panel: page.panel
                    options: page.countryOptions
                    value: page.panel && page.panel.settings
                           ? page.panel.settings.calendarCountry : ""
                    placeholder: "Auto (" + (page.panel && page.panel.settings
                                            ? page.panel.settings.detectedCalendarCountry
                                            : "US") + ")"
                    onSelected: function (value) {
                        page.panel.settings.calendarCountry = value;
                        page.panel.settings.save();
                    }
                }
            }

            Item { width: 1; height: 6 }
        }
    }

    property var countryOptions: [{ "value": "", "label": "Auto (system locale)" }]

    Process {
        id: countriesProcess
        command: ["python3", Quickshell.shellDir + "/scripts/calendar_helper.py", "countries"]
        running: page.pageId === "weather"

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var parsed = JSON.parse(text);
                    if (parsed && Array.isArray(parsed.countries))
                        page.countryOptions = [{ "value": "", "label": "Auto (system locale)" }]
                                                .concat(parsed.countries);
                } catch (error) {
                }
            }
        }
    }
}
