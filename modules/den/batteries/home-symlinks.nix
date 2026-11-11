{ inputs, ... }:
let
  description = ''
    Create symlinks to the local flake checkout, enabling GNU Stow-like
    management of dotfiles.

    ## Motivation

    Home Manager's `lib.file.mkOutOfStoreSymlink` creates symlinks to files that are potentially outside of the Nix store. But when used with a relative path, for example

    xdg.configFile."my-app/settings.json" =
      config.lib.file.mkOutOfStoreSymlink ./settings.json;

    the resulting symlink will point to a path in the Nix store. The Nix store
    is read-only, so this leaves you with a file that can only be changed by a
    rebuild.

    This battery instead links to the file in your local flake checkout, so the
    symlink target stays editable without a rebuild, yet can still be version-
    controlled.

    ## Usage

       # for one user
       den.aspects.my-user.includes = [ den.batteries.home-symlinks ];

    or globally:

       den.default.includes = [ den.batteries.home-symlinks ];

    Then, in the `homeManager` block of your aspect:

       xdg.configFile."my-app/settings.json" =
         config.lib.file.mkRelativeSymlink ./settings.json;

    The battery also adds two things:

    1. The `home.flakeDirectory` option sets the local checkout path
       (default: `~/garden`).
    2. `checkSymlinkTargets` activation stops the switch when a link
       target does not exist.
  '';

  symlinks = _: {
    name = "home-symlinks";
    homeManager =
      {
        config,
        pkgs,
        lib,
        ...
      }:
      {
        options.home.flakeDirectory = lib.mkOption {
          type = lib.types.str;
          default = "${config.home.homeDirectory}/garden";
          defaultText = "\${config.home.homeDirectory}/garden";
          description = "Absolute path to this flake's checkout.";
        };

        config = {
          # Make out-of-store symlinks by translating an in-store, relative
          # path. The result is an absolute path to some location in this flake
          # directory.
          lib.file.mkRelativeSymlink =
            path:
            let
              # `self` is copied to the store as-is, so its outPath will be the
              # prefix of any path literal inside this flake
              root = "${inputs.self.outPath}/";
              p = toString path;
            in
            if lib.hasPrefix root p then
              {
                source = config.lib.file.mkOutOfStoreSymlink "${config.home.flakeDirectory}/${lib.removePrefix root p}";
              }
            else
              throw "mkRelativeSymlink: ${p} is not inside this flake (${inputs.self.outPath})";

          # mkOutOfStoreSymlink can't validate anything, since at eval time the
          # target is just a string. This check walks the new generation's
          # home-files and fails if any symlink's target doesn't exist.
          home.activation.checkSymlinkTargets = config.lib.dag.entryBefore [ "checkLinkTargets" ] (
            let
              storeDir = lib.escapeShellArg builtins.storeDir;
              check = pkgs.writeShellScript "check-symlink-targets" ''
                ${config.lib.bash.initHomeManagerLib}

                newGenFiles="$1"
                exitCode=0

                while IFS= read -r -d "" link; do
                  target="$(readlink "$link")"

                  # mkOutOfStoreSymlink builds a store path that is *itself* a
                  # symlink to the real target, so we must resolve one extra
                  # level
                  if [[ "$target" == ${storeDir}/* && -L "$target" ]]; then
                    resolved="$(readlink "$target")"
                    case "$resolved" in
                      # Store-internal symlinks are valid by closure, so only
                      # follow links that point outside the store
                      ${storeDir}/*) ;;
                      *) target="$resolved" ;;
                    esac
                  fi

                  # -e follows symlinks, so this catches broken chains at any
                  # depth
                  if [[ ! -e "$target" ]]; then
                    errorEcho "checkSymlinkTargets: dangling link ''${link#"$newGenFiles"/} → $target"
                    exitCode=1
                  fi
                done < <(find "$newGenFiles" -type l -print0)

                exit $exitCode
              '';
            in
            # NOTE: newGenPath points at the generation *about* to be linked
            ''
              bash ${check} "$(readlink -e "$newGenPath/home-files")" || exit 1
            ''
          );
        };
      };
  };
in
{
  den.batteries.home-symlinks = {
    inherit description;
    name = "home-symlinks";
    includes = [ symlinks ];
  };
}
