{ inputs, ... }: {
  flake-file.inputs = {
    zen-browser.url = "github:0xc000022070/zen-browser-flake/beta";
    firefox-addons.url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
  };

  den.aspects.apps.zen-browser = {
    homeManager = { config, inputs', ... }: {
      imports = [ inputs.zen-browser.homeModules.beta ];

      programs.zen-browser = {
        enable = true;
        # Use unwrapped package to configure app name (so there's no "Beta")
        unwrappedPackage = inputs'.zen-browser.packages.beta-unwrapped.override {
          applicationName = "Zen";
        };
        setAsDefaultBrowser = true;
        policies = import ./_policies.nix;
        profiles = import ./_profiles.nix { firefox-addons = inputs'.firefox-addons.packages; };
      };

      # Don't warn about overwriting profiles.ini
      home.file."${config.programs.zen-browser.configPath}/profiles.ini".force = true;
    };

    # Pin Zen to the Dock. Consumed per-user by
    # darwin.system-defaults.preferences.dock: `config` resolves to each
    # consuming user's own Home Manager config, so every user pins their own
    # Zen package.
    dock-apps = { config, ... }: [ "${config.programs.zen-browser.package}/Applications/Zen.app" ];
  };
}
