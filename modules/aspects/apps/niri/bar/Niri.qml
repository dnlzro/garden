pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Niri's workspaces and windows, from its event stream
Singleton {
    id: root

    property var workspaces: []
    // By ID, with only the parts that the bar uses
    property var windows: ({})
    property bool overview: false
    // Window IDs, from the most recently focused
    property var recent: []
    // When each window opened, except for those that were here before the bar
    property var openedAt: ({})
    // The windows that were floating before the bar started
    property var floatingBefore: []

    // Mod+F, for whichever screen is focused
    signal fullAsked
    // Mod+Alt+U, I, J, and K, for the focused window if it's floating
    signal snapAsked(corner: string)

    // One entry per column, from left to right
    function columns(workspace: var): var {
        const found = {};
        for (const w of Object.values(windows)) {
            if (w.workspace !== workspace?.id || w.column === null)
                continue;
            const column = found[w.column] ?? {
                index: w.column,
                windows: [],
                x: null,
                width: 0,
                height: 0,
                active: false
            };
            column.windows.push(w.id);
            column.x = w.x ?? column.x;
            column.width = Math.max(column.width, w.width);
            column.height = Math.max(column.height, w.height);
            column.active = column.active || w.id === workspace.active_window_id;
            found[w.column] = column;
        }
        return Object.values(found).sort((a, b) => a.index - b.index);
    }

    function action(name: string, args: var): void {
        actions.write(JSON.stringify({
            Action: {
                [name]: args ?? {}
            }
        }) + "\n");
        actions.flush();
    }

    function focusWorkspace(id: int): void {
        action("FocusWorkspace", {
            reference: {
                Id: id
            }
        });
    }

    function summary(w: var): var {
        return Object.assign({
            id: w.id,
            workspace: w.workspace_id,
            floating: w.is_floating,
            pid: w.pid,
            exception: Floats.exceptionFor(w.app_id ?? "", w.title ?? "")
        }, place(w.layout));
    }

    function place(layout: var): var {
        return {
            column: layout.pos_in_scrolling_layout?.[0] ?? null,
            x: layout.tile_pos_in_workspace_view?.[0] ?? null,
            y: layout.tile_pos_in_workspace_view?.[1] ?? null,
            width: layout.tile_size[0],
            height: layout.tile_size[1]
        };
    }

    function byId(list: var): var {
        const map = {};
        for (const w of list)
            map[w.id] = w;
        return map;
    }

    // Windows can change their titles many times a second, so skip updates that
    // don't affect the bar
    function updateWindows(changes: list<var>): void {
        const changed = changes.filter(w => JSON.stringify(w) !== JSON.stringify(windows[w.id]));
        if (changed.length)
            windows = Object.assign({}, windows, byId(changed));
    }

    function focused(id: int): void {
        recent = [id, ...recent.filter(other => other !== id && windows[other])];
    }

    function updateWorkspaces(change: var): void {
        workspaces = workspaces.map(w => Object.assign({}, w, change(w)));
    }

    function handle(event: var): void {
        const [name, data] = Object.entries(event)[0];
        switch (name) {
        case "WorkspacesChanged":
            workspaces = data.workspaces.sort((a, b) => a.idx - b.idx);
            break;
        case "WorkspaceActivated":
            const output = workspaces.find(w => w.id === data.id)?.output;
            updateWorkspaces(w => ({
                        is_active: w.output === output ? w.id === data.id : w.is_active,
                        is_focused: data.focused ? w.id === data.id : w.is_focused
                    }));
            break;
        case "WorkspaceActiveWindowChanged":
            updateWorkspaces(w => w.id === data.workspace_id ? {
                    active_window_id: data.active_window_id
                } : {});
            break;
        case "WindowsChanged":
            const age = w => (w.focus_timestamp?.secs ?? 0) + (w.focus_timestamp?.nanos ?? 0) / 1e9;
            recent = [...data.windows].sort((a, b) => age(b) - age(a)).map(w => w.id);
            floatingBefore = data.windows.filter(w => w.is_floating).map(w => w.id);
            windows = byId(data.windows.map(summary));
            break;
        case "WindowOpenedOrChanged":
            if (!windows[data.window.id])
                openedAt[data.window.id] = Date.now();
            updateWindows([summary(data.window)]);
            if (data.window.is_focused)
                focused(data.window.id);
            break;
        case "WindowFocusChanged":
            if (data.id !== null)
                focused(data.id);
            break;
        case "WindowClosed":
            const rest = Object.assign({}, windows);
            delete rest[data.id];
            delete openedAt[data.id];
            windows = rest;
            break;
        case "OverviewOpenedOrClosed":
            overview = data.is_open;
            break;
        case "WindowLayoutsChanged":
            updateWindows(data.changes.filter(([id]) => windows[id]).map(([id, layout]) => Object.assign({}, windows[id], place(layout))));
            break;
        }
    }

    Socket {
        path: Quickshell.env("NIRI_SOCKET")
        connected: true
        onConnectedChanged: {
            if (connected) {
                write('"EventStream"\n');
                flush();
            }
        }

        parser: SplitParser {
            onRead: line => root.handle(JSON.parse(line))
        }
    }

    Socket {
        id: actions

        path: Quickshell.env("NIRI_SOCKET")
        connected: true

        parser: SplitParser {
            onRead: line => {
                const reply = JSON.parse(line);
                if (reply.Err)
                    console.warn("Niri:", reply.Err);
            }
        }
    }
}
