{ den, ... }:
let
  # Removes quarantine from every installed Homebrew cask app, like Homebrew's
  # deprecated `--no-quarantine` flag
  #
  # NOTE: Without this, Gatekeeper prompts every time the app opens, since
  # users other than the Homebrew user can't unset quarantine xattrs.
  mkUnquarantine =
    pkgs:
    pkgs.lib.getExe (
      pkgs.writeShellApplication {
        name = "homebrew-unquarantine";
        runtimeInputs = [ pkgs.jq ];
        text = builtins.readFile ./script.sh;
      }
    );

  # Homebrew commands run as the user that owns the installation, not as root
  runAs = user: command: "/usr/bin/sudo -Hiu ${user} -- ${command}";
in
{
  den.aspects.darwin.homebrew.unquarantine = {
    darwin = { config, pkgs, ... }: {
      # nix-darwin runs this after its `homebrew` activation script, which runs
      # `brew bundle`
      system.activationScripts.postActivation.text = runAs config.homebrew.user (mkUnquarantine pkgs);
    };

    provides.to-users.homeManager = { osConfig, pkgs, ... }: {
      programs.fish.functions.brew = ''
        # Don't require sudo for `brew shellenv` (otherwise, fish always
        # prompts for sudo at startup)
        if test "$argv[1]" = shellenv
            if test (count $argv) -eq 1
                command brew shellenv fish
            else
                command brew $argv
            end
            return
        end

        ${runAs osConfig.homebrew.user "brew $argv"}
        set brew_status $status

        if test $brew_status -eq 0; and contains "$argv[1]" install reinstall upgrade
            ${runAs osConfig.homebrew.user (mkUnquarantine pkgs)}
        end

        return $brew_status
      '';
    };
  };

  den.aspects.darwin.homebrew.includes = [ den.aspects.darwin.homebrew.unquarantine ];
}
