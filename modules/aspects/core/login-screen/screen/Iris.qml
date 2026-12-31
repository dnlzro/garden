import QtQuick
import QtQuick.Shapes

// A cover with a round hole in the middle. The hole closes until it's as small as
// a dot of the time's colon, and only then fills in.
Item {
    id: root

    readonly property real cx: Math.round(width / 2)
    readonly property real cy: Math.round(height / 2)
    // From a dot to past the corners
    readonly property real radius: Login.dotSize / 2 + (Math.hypot(width, height) / 2 + 2 - Login.dotSize / 2) * Login.iris

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: Theme.desk
            strokeColor: "transparent"
            strokeWidth: -1
            fillRule: ShapePath.OddEvenFill

            PathRectangle {
                width: root.width
                height: root.height
            }
            PathAngleArc {
                centerX: root.cx
                centerY: root.cy
                radiusX: root.radius
                radiusY: root.radius
                sweepAngle: 360
            }
        }
    }

    Rectangle {
        x: root.cx - width / 2
        y: root.cy - height / 2
        width: Login.dotSize
        height: Login.dotSize
        radius: Login.dotSize / 2
        color: Theme.ink
        opacity: Login.ink
    }
}
