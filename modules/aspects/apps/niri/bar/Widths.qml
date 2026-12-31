import QtQuick

// Decides how wide each column is. Widths here are shares of the space for windows,
// like Niri's proportions.
//
// If a workspace's columns all fit on screen, the last one fills what's left, unless
// you've resized it yourself. If they don't, they all get a bit narrower, to leave
// room for the next one to peek in. Neither depends on which column is focused, so
// moving the focus never resizes anything.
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
    // to the target (`pending`)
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
                    maximized: maximized
                };
            });

            const scale = scaleFor(row.map(c => c.entry.base));
            let others = 0;
            row.forEach(({
                    id,
                    entry,
                    maximized
                }, i) => {
                entry.scale = scale;
                let target = entry.base * scale;
                if (i === row.length - 1) {
                    // Nothing peeks in after the last one
                    if (entry.base === 1)
                        target = 1;
                    if (!entry.chosen)
                        target = Math.max(target, 1 - others);
                }
                others += target;
                if (maximized || Math.abs(target - entry.target) <= 0.0005)
                    return;
                entry.target = target;
                entry.pending = true;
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

    // The width for the next window that opens in a workspace, so that it doesn't
    // have to change right after
    function offer(columns: var): var {
        const bases = columns.map(c => known[c.windows[0]]?.base ?? usual);
        const scale = scaleFor([...bases, usual]);
        const active = columns.findIndex(c => c.active);
        const last = active === -1 || active === columns.length - 1;
        const left = 1 - scale * bases.reduce((a, b) => a + b, 0);
        const width = last ? Math.max(usual * scale, left) : usual * scale;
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
        }
        entry.actual = share;
        entry.pending = false;
    }

    // Snaps to the common widths, which can be off by the scale
    function tidy(share: real): real {
        return [...presets, 1].find(p => Math.abs(share / p - 1) < 0.025) ?? share;
    }
}
