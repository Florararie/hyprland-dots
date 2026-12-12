import QtQuick
import "../core"

// A group container: several bar modules drawn together inside one rounded
// plate. In floating mode the zone already draws a pill around the group, so
// the inner plate is dropped there to avoid a box inside a box.
Item {
    id: root

    // Untyped to avoid a Bar -> BarModule -> BarGroup -> BarModule cycle.
    property var bar: null
    property var settings: null
    property var state: null
    property var media: null
    property var shellScreen: null
    property var children: []

    readonly property bool bare: root.settings !== null
                                 && root.settings.barFloating

    implicitWidth: row.implicitWidth + (root.bare ? 0 : 14)
    implicitHeight: 30

    Rectangle {
        anchors.fill: parent
        radius: Theme.buttonRadius + 2
        color: Theme.overlay(0.035)
        border.width: 1
        border.color: Theme.overlay(0.05)
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 2

        Repeater {
            model: root.children

            // Loaded by URL instead of a direct BarModule reference: BarModule
            // already contains this file, and a static type reference here
            // would form a component cycle.
            delegate: Loader {
                required property var modelData

                source: "BarModule.qml"
                onLoaded: {
                    item.config = modelData;
                    item.bar = root.bar;
                    item.settings = root.settings;
                    item.state = root.state;
                    item.media = root.media;
                    item.shellScreen = root.shellScreen;
                }
            }
        }
    }
}
