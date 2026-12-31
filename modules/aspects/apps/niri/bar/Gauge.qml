import QtQuick

// A capsule split in two: what's left of the charge, and what's used
Item {
    id: root

    required property real value
    required property color fill
    readonly property int split: 2
    readonly property real filled: Math.max(height, (width - split) * Math.min(1, value))
    // Less than a pixel is too small to draw, so use the whole row instead
    readonly property bool empty: value <= 0
    readonly property bool full: filled > width - split - 1

    Block {
        visible: !root.empty
        width: root.full ? root.width : root.filled
        height: root.height
        radius: height / 2
        color: root.fill
    }

    Block {
        visible: !root.full
        x: root.empty ? 0 : root.filled + root.split
        width: root.width - x
        height: root.height
        radius: Math.min(width, height) / 2
        color: Theme.pale
    }
}
