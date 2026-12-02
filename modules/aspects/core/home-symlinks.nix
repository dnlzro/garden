{
  aspectPath,
  inputs,
  lib,
  ...
}:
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

    This aspect instead links to the file in your local flake checkout, so the
    symlink target stays editable without a rebuild, yet can still be version-
    controlled.

    ## Usage

    Tell it where your flake is checked out (unless you've already set
    `programs.nh.flake`, see below):

       homeManager = { config, ... }: {
         home.flakeDirectory = "''${config.home.homeDirectory}/nix-config";
       };

    Then include it:

       # for one user
       den.aspects.my-user.includes = [ den.aspects.core.home-symlinks ];

       # or globally
       den.default.includes = [ den.aspects.core.home-symlinks ];

    Then, in the `homeManager` block of your aspect:

       xdg.configFile."my-app/settings.json" = config.lib.file.mkSymlink ./settings.json;

    ## Private files

    For anything that shouldn't be public, like personal info or proprietary
    font files, use `mkPrivateSymlink` instead. Note: "Private" (unpublished) is
    distinct from "secret" (encrypted).

       xdg.configFile."my-app/contacts.json" =
         config.lib.file.mkPrivateSymlink ./contacts.json;

    This needs `home.privateDirectory` to be set to a directory laid out like
    this flake. Usually, this is the checkout of a separate, unpublished repo:

       home.privateDirectory = "''${config.home.homeDirectory}/nix-private";

    The real file lives in `home.privateDirectory`, at the same relative path
    it would have in this flake. So in the example above, the symlink target is
    `nix-private/modules/aspects/my-app/contacts.json`.

    On switch:

    1. If the private file doesn't exist, it's created (empty, or with
       starting content; see below) and a note is printed.
    2. A symlink to it is created at `./contacts.json` in _this_ flake's
       checkout, so it is easier to edit alongside public configuration. The
       link is also listed in a managed block in `.git/info/exclude`, so it
       won't be tracked.
    3. Links that are no longer used are removed. The private files they
       pointed to are left alone.

    To give a newly created private file some starting content:

       config.lib.file.mkPrivateSymlink {
         path = ./contacts.json;
         initial = "{}";
       };

    ## Options and checks

    1. `home.flakeDirectory` sets this flake's local checkout path. Required,
       unless `programs.nh.flake` is set to an absolute path, in which case
       that is used.
    2. `home.privateDirectory` sets where `mkPrivateSymlink` keeps private
       files, laid out like this flake (default: unset, which disables
       `mkPrivateSymlink`).
    3. `mkSymlink` fails at eval time when its file isn't in this flake.
    4. `checkSymlinkTargets` activation stops the switch when a link target
       does not exist.

    ## New hosts

    If the flake or private directory is also in `home.checkouts` (see
    core.checkouts) and isn't cloned yet, that isn't an error: the switch
    only warns, and creates nothing inside it, so the clone finds it empty.
    Links into it start working once it's cloned. The links and private files
    that live in the checkouts themselves (steps 1 and 2 above) are made on the
    next switch.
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
      let
        cfg = config.home;

        # `self` is copied to the store as-is, which means its outPath will be
        # the prefix of any path literal inside this flake
        relativeToFlake =
          fn: path:
          let
            root = "${inputs.self.outPath}/";
            p = toString path;
          in
          if lib.hasPrefix root p then
            lib.removePrefix root p
          else
            throw "${fn}: ${p} is not inside this flake (${inputs.self.outPath})";

        # mkPrivateSymlink tags its source with this attribute, so private files
        # can be collected from `home.file` without declaring them twice
        tag = "__homeSymlinksPrivateFile";

        privateFiles = lib.pipe cfg.file [
          lib.attrValues
          (lib.filter (file: file.enable && file.source ? ${tag}))
          (map (file: file.source.${tag}))
          lib.unique
        ];

        q = lib.escapeShellArg;
        # Bash associative array literal, `[key]=value ...`
        bashAssoc = f: lib.concatMapStringsSep " " (l: "[${q l.link}]=${q (f l)}") links;

        # Every private link in the flake checkout, with absolute paths
        links = map (f: {
          link = "${cfg.flakeDirectory}/${f.rel}";
          target = "${cfg.privateDirectory}/${f.rel}";
          inherit (f) initial;
        }) privateFiles;

        # Each generation records its private links (`link<TAB>target` per
        # line), so the next switch can tell which links it owns. This allows
        # them to be removed even after the private directory or flake checkout
        # moves, or if private files are disabled. This also makes rollbacks
        # clean up correctly.
        manifestName = "home-symlinks-private-links";
        manifest = pkgs.writeText manifestName (lib.concatMapStrings (l: "${l.link}\t${l.target}\n") links);

        # Checkouts that core.checkouts clones in the background, if it's used.
        # One that's missing isn't broken, just not cloned yet: nothing is
        # created inside it (so the clone finds it empty), and links into it
        # start working once it's cloned.
        checkoutPaths = map (c: c.path) (lib.attrValues (config.home.checkouts or { }));

        # Prints the checkout that $1 is in, and succeeds, if that checkout
        # isn't cloned yet
        pendingCheckoutFn = ''
          pendingCheckout() {
            local checkout
            for checkout in ${lib.escapeShellArgs checkoutPaths}; do
              if [[ ("$1" == "$checkout" || "$1" == "$checkout"/*) && ! -e "$checkout" ]]; then
                printf '%s\n' "$checkout"
                return 0
              fi
            done
            return 1
          }
        '';

        # Shared prelude for the activation steps below
        prelude = ''
          ${pendingCheckoutFn}
          flakeDir=${q cfg.flakeDirectory}
          declare -A wantedLinks=(${bashAssoc (l: l.target)})

          # ownedLinks[link]=target for each private link in the previous
          # generation
          declare -A ownedLinks=()
          oldManifest="''${oldGenPath:-}/${manifestName}"
          if [[ -n "''${oldGenPath:-}" && -f "$oldManifest" ]]; then
            while IFS=$'\t' read -r link target; do
              ownedLinks["$link"]="$target"
            done < "$oldManifest"
          fi

          # A link is ours if it still points where the previous generation
          # left it
          isOwnedLink() {
            [[ -L "$1" && "$(readlink "$1")" == "''${ownedLinks[$1]:-}" ]]
          }
        '';

        # Escape gitignore glob characters, anchor at the repo root
        excludeLines = map (f: "/${lib.escape [ "\\" "*" "?" "[" ] f.rel}") privateFiles;
        excludeBlock = pkgs.writeText "home-symlinks-exclude" (
          lib.optionalString (privateFiles != [ ]) ''
            # BEGIN home-symlinks (managed by Nix, do not edit)
            ${lib.concatStringsSep "\n" excludeLines}
            # END home-symlinks
          ''
        );

        # nh users may have already said where their flake lives
        nhFlake = config.programs.nh.flake or null;
        nhFlakeDirectory =
          # Only use it if it's an absolute, out-of-store path
          if
            lib.isString nhFlake && lib.hasPrefix "/" nhFlake && !lib.hasPrefix "${builtins.storeDir}/" nhFlake
          then
            nhFlake
          else
            null;
      in
      {
        options.home.flakeDirectory = lib.mkOption {
          type = lib.types.str;
          default =
            if nhFlakeDirectory != null then
              nhFlakeDirectory
            else
              throw ''
                home-symlinks: `home.flakeDirectory` is not set. Set it to the
                absolute path of this flake's local checkout, for example:

                  home.flakeDirectory = "''${config.home.homeDirectory}/nix-config";
              '';
          defaultText = lib.literalMD "`programs.nh.flake`, if it's an absolute path; required otherwise";
          description = "Absolute path to this flake's checkout.";
        };

        options.home.privateDirectory = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          example = lib.literalExpression ''"''${config.home.homeDirectory}/nix-private"'';
          description = ''
            Absolute path where `mkPrivateSymlink` keeps private files, laid
            out like this flake. Usually the checkout of a separate,
            unpublished repo. Leave unset if you don't use `mkPrivateSymlink`.
          '';
        };

        config = {
          # Make an out-of-store symlink from a path literal (inside this flake,
          # which evaluates to a store path), by pointing it at the same path in
          # the _local checkout_ instead
          #
          # Fails at eval time if the file isn't in this flake, so a typo (or a
          # file not yet added to the repo) is caught by `nix flake check`,
          # rather than at switch time by checkSymlinkTargets
          lib.file.mkSymlink =
            path:
            let
              rel = relativeToFlake "mkSymlink" path;
            in
            if builtins.pathExists path then
              { source = config.lib.file.mkOutOfStoreSymlink "${cfg.flakeDirectory}/${rel}"; }
            else
              throw "mkSymlink: ${rel} doesn't exist in this flake (if it's new, add it to the repo)";

          # Like mkSymlink, but the real file lives in the private directory
          # instead; accepts a path or `{ path; initial ? ""; }`
          lib.file.mkPrivateSymlink =
            arg:
            let
              args = if lib.isAttrs arg then arg else { path = arg; };
              rel = relativeToFlake "mkPrivateSymlink" args.path;
            in
            if cfg.privateDirectory == null then
              throw "mkPrivateSymlink: ${rel} needs `home.privateDirectory` to be set"
            else
              {
                source = config.lib.file.mkOutOfStoreSymlink "${cfg.privateDirectory}/${rel}" // {
                  ${tag} = {
                    inherit rel;
                    # Starting content for a newly created private file
                    initial = pkgs.writeText (lib.hm.strings.storeFileName (baseNameOf rel)) (args.initial or "");
                  };
                };
              };

          # Runs _before_ the checks, since the private files must exist already
          # for checkSymlinkTargets to pass. Also fails early if a link would
          # replace something in the flake checkout. Only needed when there are
          # private files (which implies `privateDirectory` is set).
          home.activation.preparePrivateFiles = lib.mkIf (links != [ ]) (
            lib.hm.dag.entryBefore [ "checkSymlinkTargets" ] ''
              ${prelude}
              declare -A privateInitials=(${bashAssoc (l: "${l.initial}")})
              privateErrors=0

              for link in "''${!wantedLinks[@]}"; do
                target="''${wantedLinks[$link]}"

                if [[ -e "$link" || -L "$link" ]] && ! isOwnedLink "$link"; then
                  errorEcho "preparePrivateFiles: $link already exists and isn't a private link, refusing to replace it"
                  privateErrors=1
                  continue
                fi

                # Once it's cloned, the private file is either in it, or
                # created on the next switch
                if checkout=$(pendingCheckout "$target"); then
                  warnEcho "preparePrivateFiles: $checkout isn't cloned yet, so $target isn't created"
                elif [[ ! -e "$target" ]]; then
                  noteEcho "Creating private file $target"
                  run mkdir -p "$(dirname "$target")"
                  run install -m 644 "''${privateInitials[$link]}" "$target"
                fi
              done

              if [[ $privateErrors -ne 0 ]]; then
                exit 1
              fi
              unset privateErrors
            ''
          );

          home.extraBuilderCommands = ''
            ln -s ${manifest} $out/${manifestName}
          '';

          # Always runs, even with private files turned off, so links from the
          # previous generation get cleaned up
          home.activation.linkPrivateFiles = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
            ${prelude}

            linkPrivateFiles() {
              # The links live in the flake checkout, so they're made on the
              # next switch after it's cloned
              if checkout=$(pendingCheckout "$flakeDir"); then
                if [[ ''${#wantedLinks[@]} -gt 0 ]]; then
                  warnEcho "linkPrivateFiles: $checkout isn't cloned yet, so its private links are made on the next switch"
                fi
                return
              fi

              # Remove links from the previous generation that are no longer
              # wanted (or are wanted with a different target; e.g., after the
              # private directory moved). Only touch symlinks that still point
              # exactly where we left them, so anything changed by hand is left
              # alone.
              for link in "''${!ownedLinks[@]}"; do
                [[ "''${wantedLinks[$link]:-}" == "''${ownedLinks[$link]}" ]] && continue
                if isOwnedLink "$link"; then
                  verboseEcho "Removing old private link $link"
                  run rm "$link"
                fi
              done

              # Ignore the links before creating them, so version control never
              # snapshots them
              if exclude="$(${lib.getExe pkgs.git} -C "$flakeDir" rev-parse --path-format=absolute --git-path info/exclude 2>/dev/null)"; then
                excludeTmp="$(mktemp)"
                if [[ -f "$exclude" ]]; then
                  sed '/^# BEGIN home-symlinks/,/^# END home-symlinks/d' "$exclude" > "$excludeTmp"
                fi
                cat ${excludeBlock} >> "$excludeTmp"
                if ! cmp -s "$excludeTmp" "$exclude"; then
                  run mkdir -p "$(dirname "$exclude")"
                  run cp "$excludeTmp" "$exclude"
                fi
                rm "$excludeTmp"
              elif [[ ''${#wantedLinks[@]} -gt 0 ]]; then
                warnEcho "linkPrivateFiles: $flakeDir is not a Git repo, so private links won't be ignored"
              fi

              for link in "''${!wantedLinks[@]}"; do
                target="''${wantedLinks[$link]}"
                if [[ "$(readlink "$link" 2>/dev/null)" != "$target" ]]; then
                  run mkdir -p "$(dirname "$link")"
                  run ln -sfn "$target" "$link"
                fi
              done
            }

            linkPrivateFiles
            unset -f linkPrivateFiles pendingCheckout isOwnedLink
            unset wantedLinks ownedLinks
          '';

          # mkOutOfStoreSymlink can't validate anything, since at eval time the
          # target is just a string. This check walks the new generation's
          # home-files and fails if any symlink's target doesn't exist.
          home.activation.checkSymlinkTargets = config.lib.dag.entryBefore [ "checkLinkTargets" ] (
            let
              storeDir = lib.escapeShellArg builtins.storeDir;
              check = pkgs.writeShellScript "check-symlink-targets" ''
                ${config.lib.bash.initHomeManagerLib}

                ${pendingCheckoutFn}
                newGenFiles="$1"
                exitCode=0
                declare -A pending=()

                while IFS= read -r -d "" link; do
                  target="$(readlink "$link")"

                  # mkOutOfStoreSymlink builds a store path that is _itself_ a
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
                  if [[ -e "$target" ]]; then
                    continue
                  fi
                  # Links into a checkout start working once it's cloned
                  if checkout=$(pendingCheckout "$target"); then
                    pending["$checkout"]=1
                    continue
                  fi
                  errorEcho "checkSymlinkTargets: dangling link ''${link#"$newGenFiles"/} → $target"
                  exitCode=1
                done < <(find "$newGenFiles" -type l -print0)

                for checkout in "''${!pending[@]}"; do
                  warnEcho "checkSymlinkTargets: $checkout isn't cloned yet, so links into it won't work until it is (see home.checkouts)"
                done

                exit $exitCode
              '';
            in
            # NOTE: newGenPath points at the generation _about_ to be linked
            ''
              bash ${check} "$(readlink -e "$newGenPath/home-files")" || exit 1
            ''
          );
        };
      };
  };
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;
    includes = [ symlinks ];
  };
}
