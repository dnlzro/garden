import QtQuick

// Decides how wide each column is. Widths here are shares of the space for windows,
// like Niri's proportions.
//
// A new window fills an empty workspace. If there's one window already, that one
// shrinks to half if it's wider, and the new one gets the rest. If there are more, they
// stay as they are, and the new one gets half.
//
// Otherwise, if a workspace's columns all fit on screen, the last one fills what's
// left, unless you've resized it yourself. If they don't, they all get a bit narrower,
// to leave room for the next one to peek in. Neither depends on which column is
// focused, so moving the focus never resizes anything.
QtObject {
    id: root

    // What new windows get
    readonly property real usual: 0.5
    // What Mod+R switches between
    readonly property var presets: [1 / 3, 1 / 2, 2 / 3]

    // How much narrower columns are when they don't all fit
    required property real peekScale

    // By window, with the same entry for a whole column: the width it was given
    // (`base`), whether you chose that (`chosen`), what it's multiplied by for now (`scale`), the width it should have
    // now (`target`), the last one seen (`actual`), and whether it still has to get
    // to the target (`pending`). `exact` is for windows that opened beside two or more,
    // which don't fill what's left. `yielded` is what a column was like before it shrank
    // for a new window (`to`).
    property var known: ({})
    property bool started: false
    // The last few widths that new windows were told to open with
    property var offers: []

    // `adjusting` is whether the space for windows just changed, so they might not
    // have caught up with it yet
    function run(workspaces: var, space: real, screenHeight: real, adjusting: bool): void {
        const next = {};
        for (const workspace of workspaces) {
            const columns = Niri.columns(workspace);
            const shares = columns.map(c => (c.width + Theme.gap) / space);
            const current = scaleFor(shares);
            const count = countWindows(columns);
            const opened = started ? columns.filter(c => !c.windows.some(id => known[id])) : [];
            const row = columns.map((column, i) => {
                const share = shares[i];
                const entry = recall(column, share, current);
                // After a restart, a gap on the right must have been on purpose
                if (!started && i === columns.length - 1 && shares.reduce((a, b) => a + b, 0) < 0.99)
                    entry.chosen = true;
                for (const id of column.windows)
                    next[id] = entry;
                // Changing the width of a maximized column would restore it
                const maximized = column.height > screenHeight - Theme.gap;
                if (!maximized)
                    observe(entry, share, adjusting);
                return {
                    id: column.windows[0],
                    entry: entry,
                    fresh: opened.includes(column),
                    // Whether to resize it even if it's maximized
                    force: false,
                    maximized: maximized
                };
            });
            if (opened.length === 1)
                makeRoom(row, count - 1);
            else if (row.length === 1)
                takeBack(row[0].entry);

            const scale = scaleFor(row.map(c => c.entry.base));
            let others = 0;
            row.forEach(({
                    id,
                    entry,
                    force,
                    maximized
                }, i) => {
                entry.scale = scale;
                let target = entry.base * scale;
                if (i === row.length - 1) {
                    // Nothing peeks in after the last one
                    if (entry.base === 1)
                        target = 1;
                    if (count <= 2)
                        entry.exact = false;
                    if (!entry.chosen && !entry.exact)
                        target = Math.max(target, 1 - others);
                }
                others += target;
                if (!force && (maximized || Math.abs(target - entry.target) <= 0.0005))
                    return;
                entry.target = target;
                // Rounding can mean that nothing changes, so there's no answer to wait for
                entry.pending = Math.abs(target - entry.actual) > 0.004;
                Niri.action("SetWindowWidth", {
                    id: id,
                    change: {
                        SetProportion: target * 100
                    }
                });
            });
        }
        known = next;
        started = true;
    }

    function countWindows(columns: var): int {
        return columns.reduce((sum, c) => sum + c.windows.length, 0);
    }

    // The width that a column keeps when another one opens. If it's filling what's
    // left, that's wider than its base.
    function kept(entry: var): real {
        return entry.chosen ? entry.base : Math.min(1, Math.max(entry.base, entry.target / entry.scale));
    }

    // A window just opened, beside this many others
    function makeRoom(row: var, others: int): void {
        for (const column of row) {
            const entry = column.entry;
            if (column.fresh) {
                entry.exact = others > 1;
                continue;
            }
            delete entry.yielded;
            if (others > 1) {
                entry.base = kept(entry);
            } else if (column.maximized || kept(entry) > usual) {
                entry.yielded = {
                    to: row.find(c => c.fresh).id,
                    base: entry.base,
                    chosen: entry.chosen
                };
                entry.base = usual;
                entry.chosen = false;
                column.force = column.maximized;
            }
        }
    }

    // Goes back to the width from before a window opened, once that one closes or
    // floats
    function takeBack(entry: var): void {
        if (!entry.yielded)
            return;
        const other = Niri.windows[entry.yielded.to];
        if (!other || other.floating) {
            entry.base = entry.yielded.base;
            entry.chosen = entry.yielded.chosen;
        }
        delete entry.yielded;
    }

    // The width for the next window that opens in a workspace, so that it doesn't
    // have to change right after
    function offer(columns: var): var {
        const count = countWindows(columns);
        const entries = columns.map(c => known[c.windows[0]]);
        const bases = entries.map(e => e?.base ?? usual);
        let width = 1;
        if (count === 1)
            width = 1 - Math.min(usual, entries[0] ? kept(entries[0]) : usual);
        else if (count > 1)
            width = usual * scaleFor([...entries.map(e => e ? kept(e) : usual), usual]);
        if (offers[0] !== width)
            offers = [width, ...offers.slice(0, 2)];
        return {
            width: width,
            // For Mod+R, which changes a column that's already here
            presets: presets.map(p => p * scaleFor(bases))
        };
    }

    // Full width and back
    function toggleFull(column: var): void {
        const entry = known[column.windows[0]];
        if (!entry)
            return;
        entry.chosen = entry.base === 1 || entry.target > 0.995;
        if (entry.chosen) {
            entry.base = entry.before ?? (entry.base < 1 ? entry.base : usual);
        } else {
            entry.before = entry.base;
            entry.base = 1;
        }
    }

    function scaleFor(bases: var): real {
        return bases.reduce((a, b) => a + b, 0) > 1.004 ? peekScale : 1;
    }

    // Always a copy, since a column can split in two. After a restart, columns that
    // don't all fit are already narrower, so `scale` keeps them from shrinking again.
    function recall(column: var, share: real, scale: real): var {
        const id = column.windows.find(id => known[id]);
        return Object.assign({}, known[id] ?? {
            base: offers.some(o => Math.abs(o - share) < 0.004) ? usual : tidy(share / scale),
            chosen: false,
            scale: scale,
            target: share,
            actual: share,
            pending: false
        });
    }

    function observe(entry: var, share: real, adjusting: bool): void {
        if (share === entry.actual)
            return;
        if (adjusting && Math.abs(share - entry.actual) < 0.05)
            return;
        // After asking for a width, this is the window's answer, even if it's a bit
        // off. Any other change is from someone else.
        if (!entry.pending && Math.abs(share - entry.actual) > (adjusting ? 0.05 : 0.004)) {
            entry.base = tidy(share / entry.scale);
            entry.target = share;
            entry.chosen = true;
            delete entry.yielded;
        }
        entry.actual = share;
        entry.pending = false;
    }

    // Snaps to the common widths, which can be off by the scale
    function tidy(share: real): real {
        return [...presets, 1].find(p => Math.abs(share / p - 1) < 0.025) ?? share;
    }
}
