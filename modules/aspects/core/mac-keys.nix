{
  den.aspects.core.mac-keys = {
    description = ''
      macOS-style Cmd shortcuts on NixOS, like Cmd+C and Cmd+V. keyd makes Cmd
      act as Ctrl in every app, and leaves the real Ctrl key alone. Cmd+Left and
      Cmd+Right act as Home and End, and with `apps.sway`, Cmd+Q quits the app.
    '';

    nixos = {
      services.keyd = {
        enable = true;
        keyboards.default = {
          ids = [ "*" ];
          settings = {
            main = {
              leftmeta = "layer(cmd)";
              rightmeta = "layer(cmd)";
            };
            # Keys not listed here are sent with Ctrl
            "cmd:C" = {
              # Copy, paste, and cut without Ctrl+C, which would interrupt
              # programs in a terminal
              c = "C-insert";
              v = "S-insert";
              x = "S-delete";
              # Sway's config binds the real Cmd+Q
              q = "M-q";
              left = "home";
              right = "end";
            };
            # Opt+Backspace deletes a word
            alt.backspace = "C-backspace";
            altgr.backspace = "C-backspace";
          };
        };
      };

      # Treat keyd's virtual keyboard as built in, so the trackpad is still
      # ignored while typing
      environment.etc."libinput/local-overrides.quirks".text = ''
        [keyd virtual keyboard]
        MatchUdevType=keyboard
        MatchName=keyd virtual keyboard
        AttrKeyboardIntegration=internal
      '';
    };
  };
}
