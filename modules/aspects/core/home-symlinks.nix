{
  aspectPath,
  inputs,
  lib,
  ...
}:
let
  description = ''
    Link dotfiles to their copies in your local flake checkout, like GNU Stow,
    so you can edit them without a rebuild.

    ## Motivation

    Home Manager's `lib.file.mkOutOfStoreSymlink` creates a symlink to a path
    outside the Nix store. But when used with a relative path, for example...

      xdg.configFile."my-app/settings.json" =
        config.lib.file.mkOutOfStoreSymlink ./settings.json;

    ...the resulting symlink will point to a path in the Nix store. The Nix
    store is read-only, so this leaves you with a file that can only be changed
    by a rebuild.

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

      xdg.configFile."my-app/settings.json" =
        config.lib.file.mkSymlink ./settings.json;

    ## Private files

    For anything that shouldn't be public, like personal info or proprietary
    font files, use `mkPrivateSymlink` instead. "Private" (unpublished) isn't
    "secret" (encrypted).

      xdg.configFile."my-app/contacts.json" =
        config.lib.file.mkPrivateSymlink ./contacts.json;

    This needs `home.privateDirectory` to be set to a directory laid out like
    this flake. Usually, this is the checkout of a separate, unpublished repo:

      home.privateDirectory = "''${config.home.homeDirectory}/nix-private";

    The real file lives in `home.privateDirectory`, at the same relative
    path it would have in this flake. So in the example above, the symlink
    target is `nix-private/modules/aspects/my-app/contacts.json`.

    On switch:

    1. If the private file doesn't exist, it's created (empty, or with
       starting content; see below) and a note is printed.
    2. A symlink to it is created at `./contacts.json` in _this_ flake's
       checkout, so it is easier to edit alongside public configuration. The
       link is also listed in a managed block in `.git/info/exclude`, so it
       won't be tracked.
    3. Links that are no longer used are removed. The private files they
       used to point to are left alone.

    To give a newly created private file some starting content:

      config.lib.file.mkPrivateSymlink {
        path = ./contacts.json;
        initial = "{}";
      };

    ## Checks

    1. `mkSymlink` fails at eval time when its file isn't in this flake.
    2. `checkSymlinkTargets` activation stops the switch when a link target
       does not exist.

    ## Installing new hosts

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

        # Nix copies this flake to the store, so `self.outPath` prefixes every
        # path literal in it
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

        links = map (f: {
          link = "${cfg.flakeDirectory}/${f.rel}";
          target = "${cfg.privateDirectory}/${f.rel}";
          inherit (f) initial;
        }) privateFiles;

        # Each generation records its private links (`link<TAB>target` per
        # line), so the next switch can tell which links it owns. That lets it
        # remove them after the private directory or flake checkout moves, after
        # private files are turned off, or after a rollback.
        manifestName = "home-symlinks-private-links";
        manifest = pkgs.writeText manifestName (lib.concatMapStrings (l: "${l.link}\t${l.target}\n") links);

        excludeLines = map (f: "/${lib.escape [ "\\" "*" "?" "[" ] f.rel}") privateFiles;
        excludeBlock = pkgs.writeText "home-symlinks-exclude" (
          lib.optionalString (privateFiles != [ ]) ''
            # BEGIN home-symlinks (managed by Nix, do not edit)
            ${lib.concatStringsSep "\n" excludeLines}
            # END home-symlinks
          ''
        );

        nhFlake = config.programs.nh.flake or null;
        nhFlakeDirectory =
          if
            lib.isString nhFlake && lib.hasPrefix "/" nhFlake && !lib.hasPrefix "${builtins.storeDir}/" nhFlake
          then
            nhFlake
          else
            null;

        # The activation steps below, in ./home-symlinks.bash
        script = pkgs.writeShellApplication {
          name = "home-symlinks";
          runtimeInputs = [ pkgs.git ];
          runtimeEnv = {
            FLAKE_DIR = cfg.flakeDirectory;
            # `home.checkouts` only exists when core.checkouts is included. See
            # "Installing new hosts" in the description for what a missing
            # checkout means.
            CHECKOUTS = map (c: c.path) (lib.attrValues (config.home.checkouts or { }));
            WANTED_LINKS = lib.listToAttrs (map (l: lib.nameValuePair l.link l.target) links);
            PRIVATE_INITIALS = lib.listToAttrs (map (l: lib.nameValuePair l.link "${l.initial}") links);
            EXCLUDE_BLOCK = excludeBlock;
            MANIFEST_NAME = manifestName;
            STORE_DIR = builtins.storeDir;
          };
          # Home Manager's `run`, `errorEcho`, and so on
          excludeShellChecks = [ "SC1091" ];
          text = config.lib.bash.initHomeManagerLib + builtins.readFile ./home-symlinks.bash;
        };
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
          # Throwing at eval time on a missing file means `nix flake check`
          # catches a typo, or a file not yet added to the repo, before
          # checkSymlinkTargets would at switch time.
          lib.file.mkSymlink =
            path:
            let
              rel = relativeToFlake "mkSymlink" path;
            in
            if builtins.pathExists path then
              { source = config.lib.file.mkOutOfStoreSymlink "${cfg.flakeDirectory}/${rel}"; }
            else
              throw "mkSymlink: ${rel} doesn't exist in this flake (if it's new, add it to the repo)";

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
                    initial = pkgs.writeText (lib.hm.strings.storeFileName (baseNameOf rel)) (args.initial or "");
                  };
                };
              };

          # Runs before checkSymlinkTargets, which fails unless the private
          # files already exist
          home.activation.preparePrivateFiles = lib.mkIf (links != [ ]) (
            lib.hm.dag.entryBefore [ "checkSymlinkTargets" ] ''
              ${lib.getExe script} prepare "''${oldGenPath:-}"
            ''
          );

          home.extraBuilderCommands = ''
            ln -s ${manifest} $out/${manifestName}
          '';

          # Always runs (even with private files turned off) so links from the
          # previous generation get cleaned up
          home.activation.linkPrivateFiles = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
            ${lib.getExe script} link "''${oldGenPath:-}"
          '';

          # mkOutOfStoreSymlink can't check its target, which is just a string
          # at eval time, so this fails the switch on any dangling link in the
          # new generation.
          home.activation.checkSymlinkTargets =
            config.lib.dag.entryBefore [ "checkLinkTargets" ]
              # NOTE: newGenPath points at the generation that _will_ be linked
              ''
                ${lib.getExe script} check "$(readlink -e "$newGenPath/home-files")" || exit 1
              '';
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
