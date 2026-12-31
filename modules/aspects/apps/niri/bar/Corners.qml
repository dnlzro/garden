pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

// Rounds the screen's corners, except behind a fullscreen window
Variants {
    id: root

    required property ShellScreen screen

    model: [[false, false], [true, false], [false, true], [true, true]]

    PanelWindow {
        id: corner

        required property var modelData
        readonly property bool right: modelData[0]
        readonly property bool bottom: modelData[1]
        readonly property int size: Theme.screenRadius

        screen: root.screen
        anchors {
            left: !right
            right: right
            top: !bottom
            bottom: bottom
        }
        implicitWidth: size
        implicitHeight: size
        exclusionMode: ExclusionMode.Ignore
        // Niri draws fullscreen windows over this layer
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "niri-bar-corner"
        color: "transparent"
        mask: Region {}

        // The part of the corner outside a quarter circle, drawn for the top
        // left and then turned
        Shape {
            anchors.fill: parent
            rotation: corner.right ? (corner.bottom ? 180 : 90) : (corner.bottom ? 270 : 0)
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: "black"
                strokeWidth: -1

                PathLine {
                    x: corner.size
                    y: 0
                }
                PathArc {
                    x: 0
                    y: corner.size
                    radiusX: corner.size
                    radiusY: corner.size
                    direction: PathArc.Counterclockwise
                }
                PathLine {
                    x: 0
                    y: 0
                }
            }
        }
    }
}
