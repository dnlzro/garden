# Sets up a freshly installed host from this flake, on the host itself. Once
# its OS is installed (and, on NixOS, once its users exist), run this as root
# with your security key plugged in:
#
#   sudo nix run github:dnlzro/garden#bootstrap \
#     --override-input pleasance path:/var/empty -- <host>
#
# NOTE: The override is because evaluating this flake fetches pleasance, which
# the host can't do yet if it hasn't been bootstrapped.
#
# The script:
#
# 1. Installs the host's agenix identity (see secrets.agenix), decrypting it
#    with your security key. Skipped if it's already in place.
# 2. Switches to the host's configuration without the private inputs (see
#    `garden.bootstrap.privateInputs`). This gets agenix to decrypt the host's
#    own credentials for them (e.g., core.pleasance-key).
# 3. Switches again, with everything.
#
# Then, at sign-in, each user's checkouts (this flake and pleasance) are cloned
# with their own SSH key (see core.checkouts).
#
# It's safe to run again if it stops partway, or to replace the host's current
# identity.
#
# NOTE: This is for hosts that run their own OS installer (macOS, Asahi). NixOS
# hosts installed with `install-host` (see ../install-host) don't need it, since
# their identity is copied onto the new disk, and their configuration is built
# where pleasance can be fetched.
#
# NOTE: Everything comes from the revision that `nix run` fetched (main, by
# default). You should push the host, its keys, and its rekeyed secrets first.
#
# NOTE: On macOS, it only needs Nix installed; it runs `darwin-rebuild` from
# this flake's nix-darwin, so it works before nix-darwin is installed.
{
  config,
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

      # Sets `rebuild`, `users`, `secret`, and `pub` for a host
      selectHost = ''
        selectHost() {
          case "$1" in
            ${lib.concatMapStrings (host: ''
              ${lib.escapeShellArg host.name})
                rebuild=${lib.escapeShellArg (rebuild host)}
                users=(${lib.escapeShellArgs (requiredUsers host)})
                secret="$FLAKE/"${lib.escapeShellArg (relative host.keys.age.secret)}
                pub="$FLAKE/"${lib.escapeShellArg (relative host.keys.age.pub)}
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
        ];
        runtimeEnv = {
          # This flake's source at the revision `nix run` fetched
          FLAKE = "${self}";
          HOST_NAMES = lib.concatMapStringsSep ", " (host: host.name) hosts;
          IDENTITY_PATH = garden.agenix.identityPath;
          MASTER_IDENTITY = garden.agenix.masterIdentity;
          PRIVATE_INPUTS = lib.concatStringsSep " " cfg.privateInputs;
        };
        text = selectHost + builtins.readFile ./bootstrap.bash;
      };
    };
}
