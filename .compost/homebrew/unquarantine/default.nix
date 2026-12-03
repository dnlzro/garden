{ den, ... }:
let
  # Remove quarantine from all installed Homebrew cask applications (equivalent
  # to Homebrew's deprecated `--no-quarantine` flag)
  #
  # NOTE: This is needed to avoid Gatekeeper prompts every time the app is
  # opened, since non-Homebrew users don't have the required permissions to
  # unset quarantine xattrs
  mkUnquarantine =
    pkgs:
    pkgs.lib.getExe (
      pkgs.writeShellApplication {
        name = "homebrew-unquarantine";
        runtimeInputs = [ pkgs.jq ];
        text = builtins.readFile ./script.sh;
      }
    );

  # Homebrew commands should run as the user that owns the installation, not as root
  runAs = user: command: "/usr/bin/sudo -Hiu ${user} -- ${command}";
in
{
  den.aspects.darwin.homebrew.unquarantine = {
    darwin = { config, pkgs, ... }: {
      # Runs after the built-in `homebrew` activation script, which performs the `brew bundle`
      # install/upgrade step
      system.activationScripts.postActivation.text = runAs config.homebrew.user (mkUnquarantine pkgs);
    };

    provides.to-users.homeManager =
      # NOTE: `osConfig` is the enclosing host's nix-darwin config
      { osConfig, pkgs, ... }: {
        programs.fish.functions.brew = ''
          # Don't require sudo for `brew shellenv` (otherwise, fish always
          # prompts for sudo at startup)
          if test "$argv[1]" = shellenv
              if test (count $argv) -eq 1
                  # If no other arguments are specified, get the shellenv for fish
                  command brew shellenv fish
              else
                  # Otherwise, get the shellenv for the specified shell
                  command brew $argv
              end
              return
          end

          # Require sudo for everything else
          ${runAs osConfig.homebrew.user "brew $argv"}
          set brew_status $status

          # After successful imperative installs/upgrades, remove quarantine
          if test $brew_status -eq 0; and contains "$argv[1]" install reinstall upgrade
              ${runAs osConfig.homebrew.user (mkUnquarantine pkgs)}
          end

          return $brew_status
        '';
      };
  };

  den.aspects.darwin.homebrew.includes = [ den.aspects.darwin.homebrew.unquarantine ];
}
