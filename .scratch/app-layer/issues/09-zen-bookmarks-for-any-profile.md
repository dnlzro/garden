# 09: Declare Zen bookmarks for any profile, not just Default

**Status:** needs-triage

**Source:** a note in my prose review (`.scratch/desloppify/notes.md`), on the header comment in `modules/aspects/apps/browsers/zen/_bookmarks.nix`.

Zen's bookmarks are only declared for the Default profile (`programs.zen-browser.profiles.Default.bookmarks` in `modules/aspects/apps/browsers/zen/_bookmarks.nix`), and pleasance's private bookmarks are added at the same path (`pleasance/modules/aspects/apps/browsers/zen/default.nix`). Broaden this so bookmarks can be declared for other profiles too.

Things to keep in mind:

- Home Manager's Firefox module (which Zen's module imports) already has a per-profile `bookmarks` option, so this may only need `_bookmarks.nix` and pleasance's bookmarks to stop hard-coding `Default`.
- Each profile with bookmarks needs `bookmarks.force = true`, or Home Manager's assertion fails.
- Declared bookmarks replace all of a profile's bookmarks each time Zen starts, so a profile only gets them if it should lose any added in the browser.
