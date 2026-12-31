{
  den,
  garden,
  ...
}:
{
  flake-file.inputs.vicinae = {
    url = "github:vicinaehq/vicinae";
    # Keep Vicinae's own nixpkgs pin, for it and its inputs (which its cache was
    # built from). Otherwise, it has to be compiled.
    inputs.nixpkgs.autoFollow = false;
    inputs.numen.inputs.nixpkgs.autoFollow = false;
    inputs.soulver-cpp.inputs.nixpkgs.autoFollow = false;
  };

  den.aspects.apps.vicinae = {
    description = ''
      Vicinae, a launcher, with its server started at sign-in. Its settings
      are linked in place, so you can edit them without a rebuild, and it
      brings the font and themes its settings name. The themes match the side bar
      in `apps.niri`. On macOS, its scripts are linked too.

      On NixOS, it adds Vicinae's cache (`https://vicinae.cachix.org`) as a
      substituter, and gives Vicinae's input server the access to input devices
      that pasting and snippets need.
    '';

    # Font is named in ./settings.jsonc
    includes = [ den.aspects.fonts.unifora ];

    nixos = {
      # Sets up the input server
      imports = [ (garden.lib.requireInput "vicinae" "apps.vicinae").nixosModules.default ];

      nix.settings = {
        substituters = [ "https://vicinae.cachix.org" ];
        trusted-public-keys = [ "vicinae.cachix.org-1:1kDrfienkGHPYbkpNj1mWTr7Fm1+zcenzgTizIcI3oc=" ];
      };
    };

    homeManager =
      {
        config,
        inputs',
        lib,
        pkgs,
        self',
        ...
      }:
      let
        inherit (config.lib.file) mkSymlink mkPrivateSymlink;
        inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;
        # The signed app, since macOS ties permissions to the signature
        darwinPackage = self'.packages.vicinae-bin;
      in
      {
        # Home Manager's module only supports Linux
        programs.vicinae = lib.mkIf isLinux {
          enable = true;
          package = inputs'.vicinae.packages.default;
          systemd.enable = true;
          # These override ./settings.jsonc, which is still linked and editable
          mutableSettings = true;
          settings = {
            launcher_window.client_side_decorations = {
              border_width = 0;
              shadow_size = 0;
            };
          };
        };

        # Qt only follows the system's light and dark modes by itself on GNOME and
        # KDE. This makes it ask the desktop portal.
        systemd.user.services.vicinae = lib.mkIf isLinux {
          Service.Environment = [ "QT_QPA_PLATFORMTHEME=xdgdesktopportal" ];
        };

        home.packages = lib.mkIf isDarwin [ darwinPackage ];

        launchd.agents.vicinae = lib.mkIf isDarwin {
          enable = true;
          config = {
            ProgramArguments = [
              "${darwinPackage}/Applications/Vicinae.app/Contents/MacOS/vicinae-cli"
              "server"
            ];
            RunAtLoad = true;
            KeepAlive = {
              Crashed = true;
              SuccessfulExit = false;
            };
            ProcessType = "Interactive";
          };
        };

        xdg.configFile."vicinae/settings.json" = mkSymlink ./settings.jsonc;
        xdg.dataFile."vicinae/themes/garden-dark.toml" = mkSymlink ./themes/garden-dark.toml;
        xdg.dataFile."vicinae/themes/garden-light.toml" = mkSymlink ./themes/garden-light.toml;
        xdg.dataFile."vicinae/scripts" = lib.mkIf isDarwin (mkSymlink ./scripts);

        xdg.dataFile."vicinae/snippets/snippets.json" = mkPrivateSymlink ./snippets.json;
      };
  };
}
