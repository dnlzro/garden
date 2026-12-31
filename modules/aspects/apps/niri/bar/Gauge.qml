import QtQuick

// A row split in two, like a pair of columns: charged and empty
Item {
    id: root

    required property real value
    required property color fill
    readonly property int split: 2
    readonly property real filled: (width - split) * Math.min(1, Math.max(0, value))
    // Less than a pixel is too small to draw, so use the whole row instead
    readonly property bool empty: filled < 1
    readonly property bool full: filled > width - split - 1

    Block {
        visible: !root.empty
        width: root.full ? root.width : root.filled
        height: root.height
        color: root.fill
    }

    Block {
        visible: !root.full
        x: root.empty ? 0 : root.filled + root.split
        width: root.width - x
        height: root.height
        color: Theme.pale
    }
}
