{
  den,
  inputs,
  ...
}:
let

  # Built against this host's `pkgs`, so a host on another `nixpkgs` pin doesn't
  # pull a second glibc/GTK/FFmpeg closure
  zenPackage = pkgs: (import inputs.zen-browser { inherit pkgs; }).beta-unwrapped;

  # Rename the app to "Zen", so it isn't "Zen Browser (Beta)"
  zenMacPackage = pkgs: (zenPackage pkgs).override { applicationName = "Zen"; };

  zenApp = pkgs: "${zenMacPackage pkgs}/Applications/Zen.app";
in
{
  flake-file.inputs = {
    # The beta branch only moves on beta releases. main also gets twilight
    # bumps, so it churns more.
    zen-browser.url = "github:0xc000022070/zen-browser-flake/beta";
    firefox-addons.url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
  };

  den.aspects.apps.browsers.zen = {
    description = ''
      Zen, a Firefox browser, from its beta releases, with its add-ons,
      bookmarks, keyboard shortcuts, policies, and profiles. On macOS, the app is
      renamed to just "Zen". It can be pinned to the Dock (see
      `macos.dock-apps`) and opened for web links (see `macos.file-handlers`).
    '';

    includes = [ den.aspects.apps.browsers.bookmarks ];

    homeManager =
      {
        browser-bookmarks,
        config,
        pkgs,
        ...
      }:
      {
        imports = [
          inputs.zen-browser.homeModules.beta
          # NOTE: Nearly all profile options (bookmarks, settings, containers,
          # etc.) come from Home Manager's Firefox module, which Zen's module
          # imports. Zen-specific ones (spaces, pins, sessions) come from Zen's
          # own module.
          ./_addons.nix
          (import ./_bookmarks.nix browser-bookmarks)
          ./_keyboard-shortcuts.nix
          ./_policies.nix
          ./_profiles.nix
        ];

        # NOTE: On rose-linux, Zen decodes video on the CPU, because Firefox's
        # sandbox blocks the M1's hardware decoder
        # (https://bugzilla.mozilla.org/show_bug.cgi?id=2080696). Setting
        # `MOZ_DISABLE_RDD_SANDBOX=1` gets around that, but a malicious video
        # could then reach your files. Once Zen has the fix, remove
        # modules/hosts/rose-linux/firefox.nix.
        programs.zen-browser = {
          enable = true;
          # NOTE: Zen's module only injects `policies` and
          # `enablePrivateDesktopEntry` into its default package, so pass them
          # through here.
          unwrappedPackage =
            if pkgs.stdenv.hostPlatform.isDarwin then
              zenMacPackage pkgs
            else
              (zenPackage pkgs).override {
                inherit (config.programs.zen-browser) policies enablePrivateDesktopEntry;
              };
        };

        home.file."${config.programs.zen-browser.configPath}/profiles.ini".force = true;
      };

    dock-apps = { pkgs, ... }: [ (zenApp pkgs) ];

    file-types =
      { pkgs, ... }:
      {
        app = zenApp pkgs;
        utis = [
          "public.html"
          "public.xhtml"
        ];
        schemes = [ "http" ];
      };
  };
}
