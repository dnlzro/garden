{
  config,
  den,
  garden,
  inputs,
  lib,
  rootPath,
  self,
  ...
}:
let
  cfg = config.garden.bootstrap;
in
{
  options.garden.bootstrap.privateInputs = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = ''
      Inputs a new host can't fetch until it has switched once (e.g., private
      repos that are fetched with credentials from agenix). The bootstrap's
      first switch replaces each with an empty directory.
    '';
  };

  config.perSystem =
    {
      config,
      pkgs,
      system,
      ...
    }:
    let
      hosts = lib.filter (host: host.system == system) garden.hosts;

      rebuild =
        host:
        if host.class == "darwin" then
          lib.getExe' inputs.darwin.packages.${system}.darwin-rebuild "darwin-rebuild"
        else
          lib.getExe' pkgs.nixos-rebuild-ng "nixos-rebuild";

      # On NixOS, the users must exist already, since nothing gives them a
      # password
      requiredUsers = host: lib.optionals (host.class == "nixos") (lib.attrNames host.users);

      # Relative to the flake's root and resolved at runtime, since a host's
      # identity may not exist yet
      relative = path: lib.removePrefix "${toString rootPath}/" (toString path);

      selectHost = ''
        selectHost() {
          case "$1" in
            ${lib.concatMapStrings (host: ''
              ${lib.escapeShellArg host.name})
                rebuild=${lib.escapeShellArg (rebuild host)}
                users=(${lib.escapeShellArgs (requiredUsers host)})
                secret="$FLAKE/"${lib.escapeShellArg (relative host.keys.age.secret)}
                pub="$FLAKE/"${lib.escapeShellArg (relative host.keys.age.pub)}
                impermanence=${
                  lib.boolToString (host.class == "nixos" && host.hasAspect den.aspects.core.impermanence)
                }
                identity_path=${lib.escapeShellArg host.keys.age.path}
                ;;
            '') hosts}
            *) die "can't bootstrap '$1' on ${system}; pass one of: $HOST_NAMES" ;;
          esac
        }
      '';
    in
    {
      packages.bootstrap = pkgs.writeShellApplication {
        name = "bootstrap";
        runtimeInputs = [
          pkgs.age
          config.packages.age-plugin-fido2prf-fixed
        ]
        ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
          pkgs.btrfs-progs
          pkgs.e2fsprogs
          pkgs.util-linux
        ];
        runtimeEnv = {
          FLAKE = "${self}";
          HOST_NAMES = lib.concatMapStringsSep ", " (host: host.name) hosts;
          MASTER_IDENTITY = garden.agenix.masterIdentity;
          PRIVATE_INPUTS = lib.concatStringsSep " " cfg.privateInputs;
        };
        text = selectHost + builtins.readFile ./impermanence.bash + builtins.readFile ./bootstrap.bash;
      };

      checks = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        bootstrap-impermanence = pkgs.testers.runNixOSTest ./_test.nix;
      };
    };
}
