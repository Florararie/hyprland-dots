import QtQuick
import "../core"
import "../services"

// A single drop zone of the bar (left, center or right). Modules are laid out
// left-to-right; "flex" modules share the space left over in the zone.
//
// This is positioned by hand rather than with a Row: a module that hides
// itself has to vanish from the layout completely, including the spacing on
// either side. Hiding the wrapper with `visible: false` is not an option
// because Qt also forces every child invisible, which would permanently kill
// the module's own visibility binding.
Item {
    id: root

    property var modules: []
    // Kept as an untyped reference: Bar contains BarSection, and a typed
    // property here would declare a circular component dependency.
    property var bar: null
    property SettingsStore settings: null
    property ShellState state: null
    property MediaController media: null
    property var shellScreen: null
    property real flexSpace: 0
    property real spacing: 6

    readonly property bool floating: bar !== null && bar.settings !== null
                                     && bar.settings.barFloating
    // Pills are the module's own geometry plus a type-specific inset, so
    // everything drawn is also selectable. Modules already carry their own
    // inner padding where they need it.
    // Never shorter than a module's own content, or the pill clips it.
    readonly property real pillHeight: Math.max(30, (bar ? bar.barHeight : 44) - 8)

    implicitHeight: floating ? pillHeight : 30
    height: implicitHeight

    // Width the zone would have with no flexible modules. Computed from the
    // wrappers so it never feeds back through implicitWidth.
    readonly property real baseWidth: {
        var total = 0;
        var shown = 0;
        for (var i = 0; i < repeater.count; i++) {
            var item = repeater.itemAt(i);
            if (item && !item.hiddenModule) {
                total += item.baseWidth;
                shown++;
            }
        }
        if (shown > 1)
            total += spacing * (shown - 1);
        return total;
    }

    // Left edge of a wrapper, skipping hidden modules and their spacing.
    // N visible predecessors mean N gaps before this wrapper: N-1 between
    // themselves and one leading gap. Counting gaps only *between* items left
    // the second module in every zone glued to the first one.
    function positionFor(index) {
        var width = 0;
        var shown = 0;
        for (var i = 0; i < index; i++) {
            var item = repeater.itemAt(i);
            if (!item || item.hiddenModule)
                continue;
            width += item.baseWidth;
            shown++;
        }
        return shown > 0 ? width + spacing * shown : 0;
    }

    Repeater {
        id: repeater
        model: root.modules

        delegate: Item {
            id: wrapper
            required property var modelData
            required property int index

            readonly property bool isFlex: modelData.type === "flex"
            readonly property bool isGroup: modelData.type === "group"
            // Dividers, separators and spacers are structure, not modules, so
            // they stay bare instead of getting a pill of their own.
            readonly property bool structural: modelData.type === "divider"
                                               || modelData.type === "separator"
                                               || modelData.type === "space"
            readonly property bool showPill: root.floating && !isFlex && !structural
            // Modules draw their own padding, except the window title, whose
            // text is flush with its bounds. Workspaces need a hair of room so
            // the active-workspace overlay never touches the pill edge.
            readonly property real pillInset: {
                if (!showPill)
                    return 0;
                if (modelData.type === "title")
                    return 10;
                if (modelData.type === "workspaces")
                    return 4;
                return 0;
            }
            readonly property real baseWidth: isFlex
                                              ? 0
                                              : (isGroup ? groupLoader.implicitWidth
                                                         : module.implicitWidth)
                                                + (modelData.gap ? modelData.gap : 0)
                                                + pillInset * 2

            // Set by BarModule when its content asks to be out of the bar.
            property bool hiddenModule: false

            x: root.positionFor(index)
            width: hiddenModule ? 0 : (isFlex ? root.flexSpace : baseWidth)
            height: root.floating ? root.pillHeight : 30
            // Clipping and disabling keep a zero-width module from drawing
            // over its neighbours or catching their pointer events.
            clip: hiddenModule
            enabled: !hiddenModule
            opacity: hiddenModule ? 0 : 1

            // The module object does not exist yet while this component is
            // being built, so the binding is installed once it does.
            Component.onCompleted: hiddenModule = Qt.binding(function () {
                return !isFlex && module.moduleHidden;
            })

            Rectangle {
                anchors.fill: parent
                // A per-module gap is space outside the pill, not dead space
                // inside it; the module stays centred in the pill itself.
                anchors.rightMargin: wrapper.showPill
                                     ? (modelData.gap ? modelData.gap : 0)
                                     : 0
                visible: wrapper.showPill
                radius: Theme.buttonRadius + 3
                color: Theme.alpha(Theme.surface, 0.96)
                border.width: 1
                border.color: Theme.overlay(0.07)
            }

            // Swallows right clicks inside a module's own bounds when the
            // module itself does not use them, so only genuinely empty bar
            // space can open the dashboard. Modules that handle right clicks
            // have their own MouseArea above this one.
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton
            }

            BarModule {
                id: module
                anchors.left: parent.left
                // anchors.left controls x, so the pill inset has to be an
                // anchor margin; binding x as well was silently ignored and
                // left every module glued to the left edge of its pill.
                anchors.leftMargin: wrapper.pillInset
                anchors.verticalCenter: parent.verticalCenter
                bar: root.bar
                config: wrapper.modelData
                settings: root.settings
                state: root.state
                media: root.media
                shellScreen: root.shellScreen
            }

            // Groups are loaded by URL rather than as a static type: they
            // contain BarModules themselves, and a typed reference here would
            // form a component cycle.
            Loader {
                id: groupLoader
                anchors.left: parent.left
                anchors.leftMargin: wrapper.pillInset
                anchors.verticalCenter: parent.verticalCenter
                visible: wrapper.isGroup
                source: wrapper.isGroup ? "BarGroup.qml" : ""
                onLoaded: {
                    item.bar = root.bar;
                    item.settings = root.settings;
                    item.state = root.state;
                    item.media = root.media;
                    item.shellScreen = root.shellScreen;
                    item.children = wrapper.modelData.children || [];
                }
            }
        }
    }
}
