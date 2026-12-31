pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

// Everything on one screen: the bar, its labels and menu, the reserved space, and
// the rounded corners
Scope {
    id: root

    required property ShellScreen modelData
    required property bool tuck

    readonly property real screenWidth: modelData.width
    readonly property var workspaces: Niri.workspaces.filter(w => w.output === modelData.name)
    readonly property var workspace: workspaces.find(w => w.is_active) ?? null
    readonly property var columns: Niri.columns(workspace)
    readonly property var activeColumn: columns.find(c => c.active) ?? null
    // Whether the active window is maximized to the edges, without gaps (Mod+M)
    readonly property bool edgeToEdge: (activeColumn?.height ?? 0) > modelData.height - Theme.gap

    // Whether Tuck leaves the bar out because windows don't need its space
    readonly property bool roomy: {
        if (columns.length === 0)
            return true;
        // A lone column is centred, so it needs the same room on both sides
        if (columns.length === 1)
            return (screenWidth - columns[0].width) / 2 >= Theme.lane + Theme.gap;
        // Columns shrink a bit once the bar has its space. Comparing with a fixed
        // width, a bit under what's left beside the bar, stops them from going
        // back and forth.
        const total = columns.reduce((sum, c) => sum + c.width + Theme.gap, -Theme.gap);
        return total < 0.985 * (screenWidth - Theme.reserved - 2 * Theme.gap);
    }
    readonly property bool tucked: tuck && !roomy
    readonly property bool barShown: !tucked || laneHover.hovered || menuOpen || flash.running

    readonly property int reservedLeft: !tuck || (roomy && columns.length > 1) ? Theme.reserved : 0
    readonly property int reservedRight: !tuck ? Theme.reserved : 0

    property bool menuOpen: false

    // --- Keeping the focused column on its edge of the screen ---
    // When the reserved space changes, Niri only makes sure that the focused
    // column is on screen, so it can end up a bit off the edge it was on.

    // By workspace: the edge that its focused column was on, and the space that was
    // reserved at the time
    property var edges: ({})

    function settle(): void {
        const id = workspace?.id;
        const column = activeColumn;
        if (id === undefined || column === null || column.x === null) {
            delete edges[id];
            return;
        }

        const reserved = `${reservedLeft} ${reservedRight}`;
        const left = Math.abs(column.x - reservedLeft - Theme.gap) < 4;
        const right = Math.abs(screenWidth - reservedRight - Theme.gap - column.x - column.width) < 4;
        const last = edges[id];
        const changed = last !== undefined && last.reserved !== reserved;
        const before = changed && last.window === workspace.active_window_id ? last.edge : null;
        edges[id] = {
            window: workspace.active_window_id,
            reserved: reserved,
            edge: left && right ? "both" : left ? "left" : right ? "right" : null
        };

        if (!changed || !workspace.is_focused)
            return;

        // Which end of the columns to scroll to
        let end = null;
        const total = columns.reduce((sum, c) => sum + c.width + Theme.gap, Theme.gap);
        if (total <= screenWidth - reservedLeft - reservedRight + 1) {
            // They all fit, so none should be cut off, even the unfocused ones
            const first = columns[0];
            const final = columns[columns.length - 1];
            if (first.x === null || first.x < reservedLeft + Theme.gap - 2)
                end = "First";
            else if (final.x === null || final.x + final.width > screenWidth - reservedRight - Theme.gap + 2)
                end = "Last";
        } else if (before === "left" && !left) {
            end = "Last";
        } else if (before === "right" && !right) {
            end = "First";
        }
        if (end === null)
            return;

        // Scroll away and back, so Niri brings the column in from the right side
        Niri.action(`FocusColumn${end}`);
        Niri.action("FocusColumn", {
            index: column.index
        });
        if (before !== null)
            edges[id].edge = before;
    }

    onWorkspaceChanged: settling.restart()
    onColumnsChanged: settling.restart()
    onReservedLeftChanged: settling.restart()
    onReservedRightChanged: settling.restart()

    Timer {
        id: settling

        interval: 150
        onTriggered: root.settle()
    }

    // --- Showing the bar for a moment after switching workspaces ---

    readonly property int workspaceId: workspace?.id ?? -1

    onWorkspaceIdChanged: {
        if (tuck)
            flash.restart();
        menuOpen = false;
    }

    Timer {
        id: flash

        interval: 1100
    }

    // --- Windows ---

    // The desktop, which config.kdl also puts behind the Overview
    PanelWindow {
        screen: root.modelData
        anchors {
            left: true
            right: true
            top: true
            bottom: true
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "niri-bar-desktop"
        color: Theme.desk
    }

    PanelWindow {
        id: bar

        screen: root.modelData
        anchors {
            left: true
            top: true
            bottom: true
        }
        implicitWidth: Theme.lane
        exclusiveZone: root.reservedLeft
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "niri-bar"
        color: "transparent"
        // While the bar is hidden, only the edge of the screen brings it back
        mask: Region {
            width: root.barShown ? lane.width : 2
            height: bar.height
        }

        HoverHandler {
            id: laneHover
        }

        // Marks for the workspaces, in the gap that the hidden bar leaves
        Column {
            x: 2.5
            y: Theme.padding
            spacing: Theme.rowGap
            opacity: root.barShown || root.edgeToEdge ? 0 : 1

            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                }
            }

            Repeater {
                model: root.workspaces.length

                Item {
                    id: mark

                    required property int index
                    readonly property bool current: root.workspaces[index]?.is_active ?? false

                    width: 3
                    height: Theme.rowHeight

                    Block {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 3
                        height: mark.current ? 20 : 10
                        color: mark.current ? Theme.ink : Theme.low
                    }
                }
            }
        }

        Rectangle {
            id: lane

            x: root.barShown ? 0 : -Theme.lane - 1
            // An edge-to-edge window has no gap for the bar to cover
            width: root.edgeToEdge && !root.tucked ? Theme.reserved : Theme.lane
            height: parent.height
            color: Theme.desk
            topRightRadius: root.tucked ? Theme.windowRadius : 0
            bottomRightRadius: topRightRadius

            Behavior on x {
                NumberAnimation {
                    duration: 260
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theme.curve
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: root.menuOpen = false
            }

            WorkspaceMap {
                anchors.horizontalCenter: parent.horizontalCenter
                y: Theme.padding
                workspaces: root.workspaces
                fullWidth: root.screenWidth - root.reservedLeft - root.reservedRight - Theme.gap
                onPicked: id => {
                    root.menuOpen = false;
                    Niri.focusWorkspace(id);
                }
            }

            Status {
                id: status

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                onClicked: root.menuOpen = !root.menuOpen
            }
        }
    }

    // Reserves space on the right, where the next column shows
    PanelWindow {
        screen: root.modelData
        anchors {
            right: true
            top: true
            bottom: true
        }
        implicitWidth: 1
        exclusiveZone: root.reservedRight
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "niri-bar-space"
        color: "transparent"
        mask: Region {}
    }

    // Closes the menu on a click outside it
    PanelWindow {
        visible: root.menuOpen
        screen: root.modelData
        anchors {
            left: true
            right: true
            top: true
            bottom: true
        }
        margins.left: Theme.lane
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "niri-bar-outside"
        color: "transparent"

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: root.menuOpen = false
        }
    }

    // The labels and the menu
    PanelWindow {
        id: flyout

        // Room for the menu's shadow
        readonly property int margin: 28

        visible: root.menuOpen || controls.opacity > 0 || status.hovered !== "" || fading.running
        screen: root.modelData
        anchors {
            left: true
            bottom: true
        }
        margins.left: Theme.lane
        implicitWidth: Theme.gap + controls.width + margin
        implicitHeight: controls.height + 16 + margin
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "niri-bar-flyout"
        WlrLayershell.keyboardFocus: root.menuOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: "transparent"
        mask: Region {
            item: root.menuOpen ? controls : null
        }

        Item {
            id: tags

            // Keeps the window up while a label fades out
            Timer {
                id: fading

                interval: 120
            }

            Connections {
                function onHoveredChanged(): void {
                    fading.restart();
                }

                target: status
            }

            anchors.fill: parent

            Repeater {
                model: status.parts.length

                Tag {
                    required property int index
                    readonly property var info: status.parts[index]

                    y: tags.height - status.centre(index) - height / 2
                    text: info?.label ?? ""
                    warning: info?.warning ?? false
                    shown: status.hovered === info?.key && !root.menuOpen
                }
            }
        }

        Controls {
            id: controls

            x: Theme.gap + (root.menuOpen ? 0 : -6)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            opacity: root.menuOpen ? 1 : 0
            focus: true
            Keys.onEscapePressed: root.menuOpen = false

            Behavior on opacity {
                NumberAnimation {
                    duration: 140
                }
            }
            Behavior on x {
                NumberAnimation {
                    duration: 140
                }
            }
        }
    }

    Corners {
        screen: root.modelData
    }
}
