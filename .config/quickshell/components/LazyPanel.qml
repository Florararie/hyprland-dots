import QtQuick

// Builds a popout body the first time it opens and keeps it afterwards, so
// panel processes and models are not created during shell startup.
Loader {
    id: root

    // Bind this to the owning popup's `open`.
    property bool open: false
    property bool loadedOnce: false

    active: root.open || root.loadedOnce

    onOpenChanged: if (root.open)
                       root.loadedOnce = true

    // A Loader with an inactive source has no size; popups use this to keep
    // their implicit size at zero until the body exists.
    readonly property real panelWidth: root.item ? root.item.implicitWidth : 0
    readonly property real panelHeight: root.item ? root.item.implicitHeight : 0
}
