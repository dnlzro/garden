{ lib, ... }:
let
  sharedShortcuts = [
    # Unbind "New Little Window" (default: Cmd+Alt+N)
    {
      id = "zen-new-little-window";
      disabled = true;
    }
  ];
in
{
  options.programs.zen-browser.profiles = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        keyboardShortcuts = lib.mkAfter sharedShortcuts;
      }
    );
  };
}
