import QtQuick
import QtQuick.Shapes

// Rounds the screen's corners, like Niri's bar does (see
// ../../../apps/niri/bar/Corners.qml). It goes on top of everything else.
Shape {
    id: root

    preferredRendererType: Shape.CurveRenderer

    // Everything outside of a rounded rectangle
    ShapePath {
        fillColor: "black"
        fillRule: ShapePath.OddEvenFill
        strokeWidth: -1

        PathRectangle {
            width: root.width
            height: root.height
        }
        PathRectangle {
            width: root.width
            height: root.height
            // Has to match the bar's
            radius: 18
        }
    }
}
