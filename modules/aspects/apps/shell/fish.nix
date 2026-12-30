{ den, lib, ... }:
{
  den.aspects.apps.shell.fish = {
    description = ''
      The fish shell, without its greeting. On NixOS, it translates system
      shell init scripts at build time with Babelfish instead of spawning bash
      on every launch. To make it your login shell, also include
      `den.batteries.user-shell "fish"`.
    '';

    includes = [
      {
        __isPolicy = true;
        name = "apps/shell/fish/babelfish";
        fn =
          {
            host ? null,
            home ? null,
            ...
          }:
          lib.optional (host != null && (host.class or null) == "nixos" && home == null) (
            den.lib.policy.provide {
              class = "nixos";
              module.programs.fish.useBabelfish = true;
              receiver = host;
            }
          );
      }
    ];

    homeManager = {
      programs.fish = {
        enable = true;
        interactiveShellInit = ''
          set -g fish_greeting
        '';
      };
    };
  };
}
