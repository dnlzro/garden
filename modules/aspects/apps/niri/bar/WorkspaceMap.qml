pragma ComponentBehavior: Bound

import QtQuick

// One row per workspace, with a block for each column. A click switches to it.
Column {
    id: root

    required property var workspaces
    // The width that a full-width column and its gap take up
    required property real fullWidth

    signal picked(id: int)

    spacing: Theme.rowGap

    Repeater {
        model: root.workspaces.length

        Rectangle {
            id: row

            required property int index
            readonly property var workspace: root.workspaces[index]
            readonly property bool current: workspace?.is_active ?? false
            readonly property var columns: Niri.columns(workspace)
            readonly property var shares: columns.map(c => (c.width + Theme.gap) / root.fullWidth)
            readonly property var widths: {
                const n = shares.length;
                const room = Theme.content - blocks.spacing * (n - 1);
                const unit = Math.min(12, room / shares.reduce((a, b) => a + b, 0));
                const ideal = shares.map(s => Math.max(3, s * unit));
                // The minimum width can push a row over, so shrink the wider ones
                const extra = ideal.reduce((a, b) => a + b, 0) - room;
                const slack = ideal.reduce((a, w) => a + w - 3, 0);
                if (extra <= 0)
                    return ideal;
                return slack >= extra ? ideal.map(w => w - (w - 3) * extra / slack) : ideal.map(() => room / n);
            }

            width: 32
            height: Theme.rowHeight
            radius: 6
            color: hover.hovered ? Theme.deskHover : "transparent"

            HoverHandler {
                id: hover

                cursorShape: Qt.PointingHandCursor
            }

            MouseArea {
                anchors.fill: parent
                onClicked: root.picked(row.workspace.id)
            }

            // An empty workspace
            Block {
                anchors.centerIn: parent
                visible: row.columns.length === 0
                width: 5
                height: 5
                color: row.current ? Theme.ink : Theme.pale
            }

            Row {
                id: blocks

                anchors.centerIn: parent
                // More than five columns only fit closer together
                spacing: row.shares.length > 5 ? 1 : 2

                Repeater {
                    model: row.columns.length

                    Block {
                        required property int index

                        anchors.verticalCenter: parent?.verticalCenter
                        width: row.widths[index] ?? 3
                        height: row.current ? 14 : 9
                        radius: Math.min(2.5, width / 2)
                        color: !row.current ? Theme.low : row.columns[index]?.active ? Theme.ink : Theme.mid

                        Behavior on width {
                            NumberAnimation {
                                duration: 300
                                easing.type: Easing.OutCubic
                            }
                        }
                        Behavior on height {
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
}
