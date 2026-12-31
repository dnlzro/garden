pragma ComponentBehavior: Bound

import QtQuick

// One row per workspace, with a block for each column, in the middle of the bar. A
// click switches to it.
// While the bar slides away, the blocks in each row merge into a dot, and the dots
// gather in the gap beside the windows.
Item {
    id: root

    required property var workspaces
    // The width that a full-width column and its gap take up
    required property real fullWidth
    // Whether the rows are dots, or on their way there, and how far along they are
    // (0 to 1)
    required property bool gathered
    required property real away
    required property real dotOpacity

    // Moves everything over smoothly when a workspace comes or goes
    property real count: workspaces.length
    readonly property real mapTop: (height - count * (Theme.rowHeight + Theme.rowGap) + Theme.rowGap) / 2
    readonly property real dotTop: (height - (2 * count - 1) * Theme.dot) / 2

    signal picked(id: int)

    function between(shown: real, hidden: real): real {
        return shown + (hidden - shown) * away;
    }

    opacity: between(1, dotOpacity)

    Behavior on count {
        NumberAnimation {
            duration: 260
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.curve
        }
    }

    Behavior on dotOpacity {
        NumberAnimation {
            duration: 200
        }
    }

    Repeater {
        model: root.workspaces.length

        Rectangle {
            id: row

            required property int index
            readonly property var workspace: root.workspaces[index]
            readonly property bool current: workspace?.is_active ?? false
            readonly property var columns: Niri.columns(workspace)
            readonly property var shares: columns.map(c => (c.width + Theme.gap) / root.fullWidth)
            // More than five columns only fit closer together
            readonly property int spacing: shares.length > 5 ? 1 : 2
            readonly property var widths: {
                const n = shares.length;
                // An empty workspace
                if (n === 0)
                    return [5];
                const room = Theme.content - spacing * (n - 1);
                const unit = Math.min(12, room / shares.reduce((a, b) => a + b, 0));
                const ideal = shares.map(s => Math.max(3, s * unit));
                // The minimum width can push a row over, so shrink the wider ones
                const extra = ideal.reduce((a, b) => a + b, 0) - room;
                const slack = ideal.reduce((a, w) => a + w - 3, 0);
                if (extra <= 0)
                    return ideal;
                return slack >= extra ? ideal.map(w => w - (w - 3) * extra / slack) : ideal.map(() => room / n);
            }
            // The block that the others merge behind
            readonly property int front: Math.max(0, columns.findIndex(c => c.active && current))
            // Where each block's middle is
            readonly property var centres: {
                const total = widths.reduce((a, b) => a + b, spacing * (widths.length - 1));
                let x = (width - total) / 2;
                return widths.map(w => {
                    const centre = x + w / 2;
                    x += w + spacing;
                    return centre;
                });
            }

            x: (Theme.lane - width) / 2
            y: root.between(root.mapTop + index * (height + Theme.rowGap), root.dotTop + index * 2 * Theme.dot + (Theme.dot - height) / 2)
            width: 32
            height: Theme.rowHeight
            radius: 6
            color: hover.hovered && !root.gathered ? Theme.deskHover : "transparent"

            HoverHandler {
                id: hover

                enabled: !root.gathered
                cursorShape: Qt.PointingHandCursor
            }

            MouseArea {
                anchors.fill: parent
                enabled: !root.gathered
                onClicked: root.picked(row.workspace.id)
            }

            Repeater {
                model: row.widths.length

                Block {
                    id: block

                    required property int index
                    readonly property bool empty: row.columns.length === 0
                    // In the map
                    property real mapCentre: row.centres[index] ?? 0
                    property real mapWidth: row.widths[index] ?? 3
                    property real mapHeight: empty ? 5 : row.current ? 14 : 9

                    x: root.between(mapCentre, Theme.gap / 2 - row.x) - width / 2
                    anchors.verticalCenter: parent?.verticalCenter
                    width: root.between(mapWidth, Theme.dot)
                    height: root.between(mapHeight, Theme.dot)
                    radius: root.between(Math.min(2.5, mapWidth / 2), Theme.dot / 2)
                    z: index === row.front ? 1 : 0
                    // Stacked dots would have rougher edges
                    visible: index === row.front || root.away < 1
                    // The same in the map and as a dot, so that nothing flashes
                    color: {
                        if (empty)
                            return row.current ? Theme.ink : Theme.pale;
                        return !row.current ? Theme.low : row.columns[index]?.active ? Theme.ink : Theme.mid;
                    }

                    Behavior on mapCentre {
                        NumberAnimation {
                            duration: 300
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on mapWidth {
                        NumberAnimation {
                            duration: 300
                            easing.type: Easing.OutCubic
                        }
                    }
                    Behavior on mapHeight {
                        NumberAnimation {
                            duration: 200
                        }
                    }
                    Behavior on color {
                        ColorAnimation {
                            duration: 200
                        }
                    }
                }
            }
        }
    }
}
