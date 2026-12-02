# 07: Point more programs at XDG directories

**Status:** needs-triage

**Source:** a TODO comment in `modules/aspects/core/xdg.nix`, removed when this issue was filed.

`core.xdg` sets environment variables (e.g. `GOPATH`) for programs that don't follow the XDG base directory spec by default. Set them for more programs.
