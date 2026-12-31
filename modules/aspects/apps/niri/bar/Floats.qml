pragma Singleton

import QtQuick
import Quickshell

// Places floating windows when they open, or when they start floating: in the middle
// from top to bottom, unless they're in `exceptions`. They also can't take up more
// than half of the screen's width or 80% of its height. After that, you can move them
// anywhere.
Singleton {
    id: root

    // The first match counts. Titles often come after the window opens, so window
    // rules in config.kdl would miss these.
    //   app, title: what to look for
    //   float: float it even if it opened as a tiled window
    //   width, height: in logical pixels
    //   corner: "top-right" puts it in that corner of the window that opened it
    readonly property var exceptions: [
        {
            // The Bitwarden extension's pop-out. A page about Bitwarden doesn't have the
            // start of this title.
            app: /^(firefox|zen)/,
            title: /^Extension: \(Bitwarden Password Manager\)/,
            float: true,
            width: 400,
            height: 630,
            corner: "top-right"
        }
    ]

    // How long to keep a new window in place while it changes size, and how long after
    // opening it can still turn out to be an exception (in milliseconds)
    readonly property int placing: 1000
    readonly property int naming: 5000

    // By window: when to stop placing it (`until`), the window that opened it
    // (`opener`), its middle from left to right when it started floating (`middle`), and
    // the size that it had when it was last told to shrink (`asked`)
    property var known: ({})

    function maxWidth(screenWidth: real): int {
        return Math.floor(screenWidth * 0.5);
    }

    function maxHeight(screenHeight: real): int {
        return Math.floor(screenHeight * 0.8);
    }

    // The index in `exceptions`, or -1
    function exceptionFor(app: string, title: string): int {
        return exceptions.findIndex(e => e.app.test(app) && e.title.test(title));
    }

    // The most recently focused window from the same app
    function openerOf(w: var): int {
        return Niri.recent.find(id => {
            const other = Niri.windows[id];
            return other && id !== w.id && other.pid === w.pid && other.workspace === w.workspace && other.exception === -1;
        }) ?? -1;
    }

    // Returns whether any windows are still being placed
    function run(workspaces: var, screenWidth: real, screenHeight: real, left: real): bool {
        const now = Date.now();
        const ids = workspaces.map(w => w.id);
        let busy = false;

        for (const id of Object.keys(known)) {
            if (!Niri.windows[id])
                delete known[id];
        }

        for (const w of Object.values(Niri.windows)) {
            if (!ids.includes(w.workspace))
                continue;
            const exception = exceptions[w.exception];
            if (!w.floating) {
                if (exception?.float && !known[w.id] && now - (Niri.openedAt[w.id] ?? 0) < naming) {
                    known[w.id] = start(w, now);
                    Niri.action("MoveWindowToFloating", {
                        id: w.id
                    });
                    busy = true;
                }
                continue;
            }
            // It's being dragged
            if (w.x === null)
                continue;

            const before = Niri.floatingBefore.includes(w.id);
            const entry = known[w.id] ?? (known[w.id] = start(w, before ? -Infinity : now));
            // Its title just came
            if (exception && entry.exception !== w.exception && now - (Niri.openedAt[w.id] ?? 0) < naming)
                Object.assign(entry, start(w, now));

            entry.middle = entry.middle ?? w.x + w.width / 2;
            shrink(w, entry, "width", "SetWindowWidth", maxWidth(screenWidth));
            shrink(w, entry, "height", "SetWindowHeight", maxHeight(screenHeight));
            if (now > entry.until)
                continue;
            busy = true;
            if (exception?.width && !entry.sized) {
                entry.sized = true;
                Niri.action("SetWindowWidth", {
                    id: w.id,
                    change: {
                        SetFixed: Math.min(exception.width, maxWidth(screenWidth))
                    }
                });
            }
            if (exception?.height && !entry.heightened) {
                entry.heightened = true;
                Niri.action("SetWindowHeight", {
                    id: w.id,
                    change: {
                        SetFixed: Math.min(exception.height, maxHeight(screenHeight))
                    }
                });
            }
            place(w, entry, exception, screenWidth, screenHeight, left);
        }
        return busy;
    }

    function start(w: var, now: real): var {
        return {
            until: now + placing,
            opener: openerOf(w),
            exception: w.exception,
            asked: {},
            sized: false,
            heightened: false
        };
    }

    // Moves a floating window to a corner, like "top-left", a gap away from the edges
    function snap(id: int, corner: string, screenWidth: real, screenHeight: real, left: real): void {
        const w = Niri.windows[id];
        if (!w?.floating)
            return;
        // It might have just opened
        if (known[id])
            known[id].until = -Infinity;
        moveTo(id, corner.endsWith("left") ? left + Theme.gap : screenWidth - w.width - Theme.gap, corner.startsWith("top") ? Theme.gap : screenHeight - w.height - Theme.gap, left);
    }

    function moveTo(id: int, x: real, y: real, left: real): void {
        // Niri measures from the edge of the bar's reserved space
        Niri.action("MoveFloatingWindow", {
            id: id,
            x: {
                SetFixed: x - left
            },
            y: {
                SetFixed: y
            }
        });
    }

    // Only asks once per size, since some windows can't get that small
    function shrink(w: var, entry: var, side: string, action: string, most: int): void {
        if (w[side] <= most + 1) {
            delete entry.asked[side];
            return;
        }
        if (w[side] === entry.asked[side])
            return;
        entry.asked[side] = w[side];
        Niri.action(action, {
            id: w.id,
            change: {
                SetFixed: most
            }
        });
    }

    function place(w: var, entry: var, exception: var, screenWidth: real, screenHeight: real, left: real): void {
        const right = screenWidth - Theme.gap;
        // Stays around the same middle if it gets narrower
        let x = Math.max(left, Math.min(entry.middle - w.width / 2, screenWidth - w.width));
        let y = Math.max(0, (screenHeight - w.height) / 2);
        if (exception?.corner === "top-right") {
            const opener = Niri.windows[entry.opener];
            // It can be partly off screen
            const edge = opener && opener.x !== null ? Math.min(opener.x + opener.width, right) : right;
            x = Math.max(left + Theme.gap, edge - w.width - Theme.gap);
            y = (opener?.y ?? Theme.gap) + Theme.gap;
        }
        if (Math.abs(x - w.x) < 1 && Math.abs(y - w.y) < 1)
            return;
        moveTo(w.id, x, y, left);
    }
}
