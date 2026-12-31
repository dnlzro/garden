pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

// Shows a new volume or brightness for a moment, as a line in the gap below the
// windows. A window without a gap gets a tab on top of it instead, where there's
// room for a symbol and the number.
PanelWindow {
    id: root

    // Whether to show the tab
    required property bool tab
    // The middle of the space for windows
    required property real centre

    property string kind: "volume"
    property int percent: 0
    property bool muted: false
    property bool open: false
    readonly property bool silent: muted || percent === 0

    // The level as drawn, which only moves smoothly from the same kind of level
    property real value: 0
    property bool smooth: false

    function show(kind: string, percent: int, muted: bool): void {
        smooth = visible && kind === root.kind;
        root.kind = kind;
        root.percent = percent;
        root.muted = muted;
        value = Math.max(0, Math.min(1, percent / 100));
        open = true;
        closing.restart();
    }

    Behavior on value {
        enabled: root.smooth

        NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
        }
    }

    Timer {
        id: closing

        interval: 1500
        onTriggered: root.open = false
    }

    // How much of it is in view, from 0 to 1
    property real presence: open ? 1 : 0

    Behavior on presence {
        NumberAnimation {
            duration: 180
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.curve
        }
    }

    visible: open || presence > 0
    anchors {
        left: true
        right: true
        bottom: true
    }
    implicitHeight: shape.height
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "niri-bar-level"
    color: "transparent"
    // Clicks go through it
    mask: Region {}

    Gauge {
        visible: !root.tab
        x: root.centre - width / 2
        y: root.height - (Theme.gap + height) / 2
        width: 240
        height: 4
        value: root.value
        fill: root.silent ? Theme.low : Theme.ink
        opacity: root.presence
    }

    Item {
        id: tabItem

        readonly property int padding: 16
        readonly property int spacing: 12
        // Where the edges are. The gauge stays in the middle, and they fit what's
        // beside it.
        readonly property real start: gauge.x - spacing - symbol.width - padding
        property real end: gauge.x + gauge.width + spacing + glyphs.tightBoundingRect.width / 10 + padding

        Behavior on end {
            enabled: root.smooth

            NumberAnimation {
                duration: 120
            }
        }

        visible: root.tab
        y: (1 - root.presence) * height
        width: root.width
        height: root.height

        // Rounded like the windows, and flared where it meets the edge of the screen
        Shape {
            id: shape

            readonly property int r: Theme.windowRadius

            x: tabItem.start - r
            width: tabItem.end - tabItem.start + 2 * r
            height: 36
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: Theme.desk
                strokeWidth: -1
                startX: 0
                startY: shape.height

                PathArc {
                    x: shape.r
                    y: shape.height - shape.r
                    radiusX: shape.r
                    radiusY: shape.r
                    direction: PathArc.Counterclockwise
                }
                PathLine {
                    x: shape.r
                    y: shape.r
                }
                PathArc {
                    x: 2 * shape.r
                    y: 0
                    radiusX: shape.r
                    radiusY: shape.r
                }
                PathLine {
                    x: shape.width - 2 * shape.r
                    y: 0
                }
                PathArc {
                    x: shape.width - shape.r
                    y: shape.r
                    radiusX: shape.r
                    radiusY: shape.r
                }
                PathLine {
                    x: shape.width - shape.r
                    y: shape.height - shape.r
                }
                PathArc {
                    x: shape.width
                    y: shape.height
                    radiusX: shape.r
                    radiusY: shape.r
                    direction: PathArc.Counterclockwise
                }
            }
        }

        Symbol {
            id: symbol

            x: gauge.x - tabItem.spacing - width
            anchors.verticalCenter: parent.verticalCenter
            kind: root.kind
            value: root.value
            silent: root.silent
        }

        Gauge {
            id: gauge

            x: root.centre - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: 170
            height: 5
            value: root.value
            fill: root.silent ? Theme.low : Theme.ink
        }

        Label {
            id: label

            // Starts where the first digit is visible, like in Tag.qml
            x: gauge.x + gauge.width + tabItem.spacing - glyphs.tightBoundingRect.x / 10
            anchors.verticalCenter: parent.verticalCenter
            text: root.muted ? "Muted" : `${root.percent}%`
            color: root.silent ? Theme.quiet : Theme.ink
            font.pixelSize: 12

            TextMetrics {
                id: glyphs

                font.family: label.font.family
                font.features: label.font.features
                font.pixelSize: 10 * label.font.pixelSize
                text: label.text
            }
        }
    }
}
