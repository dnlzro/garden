pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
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

    readonly property bool tucked: tuck && columns.length > 0
    readonly property bool barShown: !tucked || laneHover.hovered || menuOpen || Niri.overview || flash.running

    readonly property int reservedLeft: tuck ? 0 : Theme.reserved
    readonly property real rightEdge: screenWidth - Theme.gap

    property bool menuOpen: false

    // --- Keeping columns lined up with the edges of the screen ---
    // Niri scrolls just far enough to show the focused column. This scrolls a bit
    // more when that hides the next column or leaves empty space on the right.

    // By workspace: the edge that its focused column was on, and the space that was
    // reserved at the time
    property var edges: ({})
    // What the last scroll was for, to not try again if it didn't help
    property string scrolledFor: ""

    function settle(): void {
        widths.run(workspaces, screenWidth - reservedLeft - Theme.gap, modelData.height, adjusting.running);
        if (!workspace?.is_focused)
            return;
        settings.update(widths.offer(columns));

        const id = workspace.id;
        const column = activeColumn;
        if (column === null || column.x === null) {
            delete edges[id];
            return;
        }

        const leftEdge = reservedLeft + Theme.gap;
        const left = Math.abs(column.x - leftEdge) < 4;
        const right = Math.abs(rightEdge - column.x - column.width) < 4;
        const past = edges[id];
        const before = past !== undefined && past.reserved !== reservedLeft && past.window === workspace.active_window_id ? past.edge : null;
        edges[id] = {
            window: workspace.active_window_id,
            reserved: reservedLeft,
            edge: left && right ? "both" : left ? "left" : right ? "right" : null
        };

        const stops = scrollStops(column, leftEdge, before === "left" && !left, before === "right" && !right);
        const situation = JSON.stringify([id, reservedLeft, columns]);
        if (stops.length === 0 || situation === scrolledFor)
            return;
        scrolledFor = situation;
        resting.restart();
        for (const stop of [...stops, column])
            Niri.action("FocusColumn", {
                index: stop.index
            });
        if (before !== null)
            edges[id].edge = before;
    }

    // The columns to scroll to before going back to the focused one, so that Niri
    // brings it in from the right side
    function scrollStops(column: var, leftEdge: real, offLeft: bool, offRight: bool): var {
        const first = columns[0];
        const last = columns[columns.length - 1];
        const total = columns.reduce((sum, c) => sum + c.width + Theme.gap, 0);
        if (total <= rightEdge - reservedLeft + 4) {
            // They all fit, so none should be cut off, even the unfocused ones
            if (first.x === null || first.x < leftEdge - 4)
                return [first];
            return last.x === null || last.x + last.width > rightEdge + 4 ? [last] : [];
        }

        // Empty space on the right
        if (last.x !== null && last.x + last.width < rightEdge - 4)
            return [first, last];

        const at = columns.indexOf(column);
        const next = columns[at + 1];
        if (!tuck && next && (next.x === null || next.x > rightEdge)) {
            // Line up a column on the left, as far back as still shows the whole
            // focused one and the edge of the next
            let start = at;
            let room = rightEdge - leftEdge - Theme.reserved - column.width + 4;
            while (start > 0 && room >= columns[start - 1].width + Theme.gap) {
                start--;
                room -= columns[start].width + Theme.gap;
            }
            return [last, columns[start]];
        }
        return offLeft ? [last] : offRight ? [first] : [];
    }

    onWorkspaceChanged: settling.start()
    onColumnsChanged: settling.start()
    onReservedLeftChanged: {
        adjusting.restart();
        settling.start();
    }

    Connections {
        function onFullAsked(): void {
            if (!root.workspace?.is_focused || root.activeColumn === null)
                return;
            widths.toggleFull(root.activeColumn);
            root.settle();
        }

        target: Niri
    }

    // The settings for Niri have a colour in them
    Connections {
        function onDarkChanged(): void {
            settling.start();
        }

        target: Theme
    }

    Widths {
        id: widths

        peekScale: root.tuck ? 1 : 1 - Theme.reserved / (root.screenWidth - root.reservedLeft - Theme.gap)
    }

    // Collects Niri's events about the same change
    Timer {
        id: settling

        interval: 12
        onTriggered: {
            if (!resting.running)
                root.settle();
        }
    }

    // Lets a scroll finish before looking at the columns again
    Timer {
        id: resting

        interval: 60
        onTriggered: root.settle()
    }

    // Gives windows time to resize after the reserved space changes
    Timer {
        id: adjusting

        interval: 400
        onTriggered: root.settle()
    }

    // Settings that config.kdl includes: the widths for the next window and for
    // Mod+R, and the colour of the spot where a dragged window would land
    FileView {
        id: settings

        property string written: ""

        function update(offer: var): void {
            const presets = offer.presets.map(p => `proportion ${p.toFixed(5)}`);
            const text = `// Written by Niri's side bar
layout {
    default-column-width { proportion ${offer.width.toFixed(5)}; }
    preset-column-widths { ${presets.join("; ")}; }
    insert-hint { color "${Theme.low}80"; }
}
`;
            if (text === written)
                return;
            written = text;
            setText(text);
        }

        path: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/niri-bar.kdl`
        preload: false
        printErrors: false
        // Niri would take up to half a second to notice
        onSaved: Niri.action("LoadConfigFile")
        onSaveFailed: error => console.warn("Couldn't save the settings for Niri:", FileViewError.toString(error))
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
                fullWidth: root.screenWidth - root.reservedLeft - Theme.gap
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

    // An outline around each workspace in the Overview. Niri draws this layer once
    // per workspace and zooms it out with the windows.
    PanelWindow {
        id: outline

        screen: root.modelData
        anchors {
            left: true
            right: true
            top: true
            bottom: true
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "niri-bar-outline"
        color: "transparent"
        mask: Region {}

        Rectangle {
            x: root.reservedLeft
            width: parent.width - x
            height: parent.height
            // Follows the windows' corners, a gap away
            radius: Theme.windowRadius + Theme.gap
            color: "transparent"
            border.color: Theme.cardBorder
            // Half as wide once it's zoomed out
            border.width: 2
            opacity: Niri.overview ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                }
            }
        }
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
