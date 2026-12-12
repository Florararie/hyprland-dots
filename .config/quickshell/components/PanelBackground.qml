import QtQuick
import QtQuick.Shapes
import "../core"

Item {
    id: root

    // A solid bar hangs its popouts from itself: the plate is flush with the
    // bar and flares out into concave shoulders where the two meet, so bar and
    // panel read as one pulled-down shade. A floating bar keeps the detached
    // rounded plate.
    readonly property bool attached: Theme.panelsAttached
    readonly property real corner: Theme.panelRadius
    // The shoulder is a quarter circle of this radius, so its vertical reach
    // must match its horizontal one: anything else makes the flare look like a
    // stretched ramp instead of a rolled-out sheet.
    readonly property real flare: attached ? corner : 0
    // Bezier handle for a quarter circle, so the shoulders join the bar and the
    // body tangentially instead of showing a corner.
    readonly property real handle: flare * 0.5522847498
    readonly property real cornerHandle: corner * 0.5522847498

    readonly property color fillColor: Theme.alpha(Theme.background, Theme.panelOpacity)
    readonly property color edgeColor: Theme.alpha(Theme.primary, 0.28)

    // Detached case: an ordinary rounded plate.
    Rectangle {
        anchors.fill: parent
        visible: !root.attached
        radius: root.corner
        color: root.fillColor
        border.width: 1
        border.color: root.edgeColor
    }

    // Attached case: one plate whose top edge runs the full width along the
    // bar, narrowing into the body through concave fillets on both sides.
    Shape {
        id: shape
        visible: root.attached
        x: -root.flare
        y: 0
        width: root.width + root.flare * 2
        height: root.height
        preferredRendererType: Shape.CurveRenderer

        readonly property real bodyX: root.flare
        readonly property real bodyW: root.width
        readonly property real r: root.flare
        readonly property real k: root.handle

        // Fill: the whole plate, including the top edge that tucks under the bar.
        ShapePath {
            fillColor: root.fillColor
            strokeColor: "transparent"
            strokeWidth: 0

            startX: 0
            startY: 0

            PathLine { x: shape.bodyX * 2 + shape.bodyW; y: 0 }

            // Right shoulder: leaves the bar horizontally, meets the body
            // vertically, as a quarter circle.
            PathCubic {
                control1X: shape.bodyX * 2 + shape.bodyW - shape.k
                control1Y: 0
                control2X: shape.bodyX + shape.bodyW
                control2Y: shape.r - shape.k
                x: shape.bodyX + shape.bodyW
                y: shape.r
            }

            PathLine { x: shape.bodyX + shape.bodyW; y: root.height - root.corner }

            PathCubic {
                control1X: shape.bodyX + shape.bodyW
                control1Y: root.height - root.corner + root.cornerHandle
                control2X: shape.bodyX + shape.bodyW - root.corner + root.cornerHandle
                control2Y: root.height
                x: shape.bodyX + shape.bodyW - root.corner
                y: root.height
            }

            PathLine { x: shape.bodyX + root.corner; y: root.height }

            PathCubic {
                control1X: shape.bodyX + root.corner - root.cornerHandle
                control1Y: root.height
                control2X: shape.bodyX
                control2Y: root.height - root.corner + root.cornerHandle
                x: shape.bodyX
                y: root.height - root.corner
            }

            PathLine { x: shape.bodyX; y: shape.r }

            PathCubic {
                control1X: shape.bodyX
                control1Y: shape.r - shape.k
                control2X: shape.k
                control2Y: 0
                x: 0
                y: 0
            }
        }

        // Outline: the shoulders, sides and bottom only. The straight top edge
        // is left unstroked so nothing draws a line between bar and panel.
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.edgeColor
            strokeWidth: 1

            startX: 0
            startY: 0

            PathCubic {
                control1X: shape.k
                control1Y: 0
                control2X: shape.bodyX
                control2Y: shape.r - shape.k
                x: shape.bodyX
                y: shape.r
            }

            PathLine { x: shape.bodyX; y: root.height - root.corner }

            PathCubic {
                control1X: shape.bodyX
                control1Y: root.height - root.corner + root.cornerHandle
                control2X: shape.bodyX + root.corner - root.cornerHandle
                control2Y: root.height
                x: shape.bodyX + root.corner
                y: root.height
            }

            PathLine { x: shape.bodyX + shape.bodyW - root.corner; y: root.height }

            PathCubic {
                control1X: shape.bodyX + shape.bodyW - root.corner + root.cornerHandle
                control1Y: root.height
                control2X: shape.bodyX + shape.bodyW
                control2Y: root.height - root.corner + root.cornerHandle
                x: shape.bodyX + shape.bodyW
                y: root.height - root.corner
            }

            PathLine { x: shape.bodyX + shape.bodyW; y: shape.r }

            PathCubic {
                control1X: shape.bodyX + shape.bodyW
                control1Y: shape.r - shape.k
                control2X: shape.bodyX * 2 + shape.bodyW - shape.k
                control2Y: 0
                x: shape.bodyX * 2 + shape.bodyW
                y: 0
            }
        }
    }

    // Decorative accent line, for the detached plate only: on an attached
    // panel it would read as a seam where the panel meets the bar.
    Rectangle {
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: 1
        width: Math.max(0, parent.width - 56)
        height: 2
        radius: 1
        visible: !root.attached

        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: Theme.alpha(Theme.primary, 0.75) }
            GradientStop { position: 0.5; color: Theme.alpha(Theme.secondary, 0.75) }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }
}
