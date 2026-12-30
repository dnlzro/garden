# The NixOS side of core.impermanence. It's a plain module, so ./_test.nix can
# try it in a VM without Den.
{
  config,
  lib,
  pkgs,
  utils,
  ...
}:
let
  cfg = config.garden.impermanence;

  rootSubvolume = "root";
  ranFile = "/run/wipe-root-ran";
  root = config.fileSystems."/";

  stores = {
    persist = "/persist";
    cache = "/cache";
  };

  normalize = entry: if lib.isString entry then { directory = entry; } else entry;
  isFile = entry: entry.file or null != null;
  pathOf = entry: if isFile entry then entry.file else entry.directory;
  entriesOf = kind: lib.unique (map normalize cfg.${kind});

  kept = lib.concatLists (
    lib.mapAttrsToList (
      kind: store:
      map (entry: {
        path = pathOf entry;
        inherit store;
      }) (entriesOf kind)
    ) stores
  );
  declared = map (entry: entry.path) kept ++ cfg.ephemeral;

  isWithin = parent: path: path == parent || lib.hasPrefix "${parent}/" path;

  stateDirectories = lib.concatLists (
    lib.mapAttrsToList (
      name: service:
      let
        value = service.serviceConfig.StateDirectory or [ ];
        directories = lib.concatMap (lib.splitString " ") (lib.toList value);
      in
      map (directory: {
        # `<directory>:<symlink>` makes systemd also link to the directory
        path = "/var/lib/${lib.head (lib.splitString ":" directory)}";
        from = "${name}.service's StateDirectory";
        dynamicUser = lib.elem (service.serviceConfig.DynamicUser or false) [
          true
          "true"
          "yes"
          "on"
          "1"
        ];
      }) (lib.filter (directory: directory != "") directories)
    ) (lib.filterAttrs (_: service: service.enable) config.systemd.services)
  );

  # The tmpfiles types that make files or directories
  makes = type: lib.elem (builtins.substring 0 1 type) (lib.stringToCharacters "dDvqQfFC");

  tmpfiles =
    lib.concatMap (
      rules:
      lib.concatLists (
        lib.mapAttrsToList (
          path: types:
          lib.optional (lib.any makes (lib.attrNames types)) {
            inherit path;
            from = "a tmpfiles setting";
          }
        ) rules
      )
    ) (lib.attrValues config.systemd.tmpfiles.settings)
    ++ lib.concatMap (
      rule:
      let
        fields = lib.filter (field: field != "") (
          lib.splitString " " (lib.replaceStrings [ "\t" "'" "\"" ] [ " " "" "" ] rule)
        );
      in
      lib.optional (lib.length fields > 1 && makes (lib.head fields)) {
        path = lib.elemAt fields 1;
        from = "a tmpfiles rule";
      }
    ) config.systemd.tmpfiles.rules;

  homes = lib.mapAttrsToList (name: user: {
    path = user.home;
    from = "${name}'s home";
  }) config.users.users;

  undeclared = lib.filter (
    { path, ... }:
    # systemd's folder for the state of every service with `DynamicUser`
    path != "/var/lib/private"
    && lib.any (parent: isWithin parent path) [
      "/var/lib"
      "/srv"
    ]
    && !lib.any (
      parent:
      isWithin parent path
      # `DynamicUser` moves a service's state here, and links to it
      || isWithin parent (lib.replaceStrings [ "/var/lib/" ] [ "/var/lib/private/" ] path)
    ) declared
  ) (stateDirectories ++ tmpfiles ++ homes);

  # Kept at the link that systemd makes, rather than where the state is
  keptAtLink = lib.filter (
    { path, dynamicUser, ... }: dynamicUser && lib.any (entry: isWithin path entry.path) kept
  ) stateDirectories;

  withoutPassword = lib.attrNames (
    lib.filterAttrs (
      _: user:
      user.enable
      && user.isNormalUser
      && lib.all (option: user.${option} == null) [
        "hashedPassword"
        "hashedPasswordFile"
        "initialHashedPassword"
        "initialPassword"
        "password"
      ]
    ) config.users.users
  );

  # Files that `environment.etc` copies into place, rather than linking
  copiedEtc = lib.mapAttrsToList (_: file: "/etc/${file.target}") (
    lib.filterAttrs (_: file: file.enable && file.mode != "symlink") config.environment.etc
  );

  wipePreview = pkgs.writeShellApplication {
    name = "wipe-preview";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.findutils
      pkgs.util-linux
    ];
    runtimeEnv = {
      DEVICE = root.device;
      # Sorted, so the script only changes when the paths do
      DECLARED = lib.naturalSort (lib.unique (declared ++ copiedEtc));
    };
    text = builtins.readFile ./wipe-preview.bash;
  };

  keptEnv.KEPT = lib.concatMap (entry: [
    entry.path
    entry.store
  ]) kept;

  copyState = pkgs.writeShellApplication {
    name = "copy-state";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.util-linux
    ];
    runtimeEnv = keptEnv;
    text = builtins.readFile ./copy-state.bash;
  };

  checkHidden = pkgs.writeShellApplication {
    name = "check-hidden-state";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.util-linux
    ];
    runtimeEnv = keptEnv;
    text = builtins.readFile ./check-hidden-state.bash;
  };
in
{
  options.garden.impermanence =
    let
      entries =
        description:
        lib.mkOption {
          type = lib.types.listOf lib.types.raw;
          default = [ ];
          inherit description;
        };
    in
    {
      persist = entries "What to keep in `/persist`.";
      cache = entries "What to keep in `/cache`.";
      ephemeral = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Paths that are wiped on purpose.";
      };
      trial = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "Whether to set old roots aside, and give a rescue shell.";
      };
    };

  config = {
    assertions = [
      {
        assertion = root.fsType == "btrfs" && lib.elem "subvol=${rootSubvolume}" root.options;
        message = "core.impermanence: `/` must be btrfs, mounted from the subvolume `${rootSubvolume}`.";
      }
      {
        assertion = lib.all (path: config.fileSystems ? ${path}) (
          [
            "/nix"
            "/home"
          ]
          ++ lib.attrValues stores
        );
        message = "core.impermanence: `/nix`, `/home`, `/persist`, and `/cache` each need their own mount, or the wipe would delete them.";
      }
      {
        assertion = lib.all (entry: (entry.file or null == null) != (entry.directory or null == null)) (
          entriesOf "persist" ++ entriesOf "cache"
        );
        message = "core.impermanence: every `persist` and `cache` entry needs either `directory` or `file`, and not both.";
      }
      {
        assertion = undeclared == [ ];
        message = ''
          core.impermanence: nothing says whether to keep these, so the next boot would delete them. Declare each one with `persist`, `cache`, or `ephemeral`, in the aspect it belongs to:
          ${lib.concatMapStringsSep "\n" ({ path, from, ... }: "  ${path} (${from})") (
            lib.unique undeclared
          )}'';
      }
      {
        assertion = keptAtLink == [ ];
        message = ''
          core.impermanence: these services have `DynamicUser` on, so systemd keeps their state in `/var/lib/private`, and can't start them if the usual path is a mount. Declare the path in `/var/lib/private` instead:
          ${lib.concatMapStringsSep "\n" (
            { path, from, ... }:
            "  ${lib.replaceStrings [ "/var/lib/" ] [ "/var/lib/private/" ] path} (${from})"
          ) (lib.unique keptAtLink)}'';
      }
      {
        assertion = withoutPassword == [ ];
        message = "core.impermanence: the wipe deletes passwords set with `passwd`, and these users have none in the config, so they couldn't log in with one: ${lib.concatStringsSep ", " withoutPassword}. Set `users.users.<name>.hashedPasswordFile`, or set `hashedPassword` to `!` for a user that shouldn't have a password.";
      }
    ];

    environment.persistence = lib.mapAttrs' (
      kind: store:
      let
        entries = lib.partition isFile (entriesOf kind);
      in
      lib.nameValuePair store {
        hideMounts = true;
        files = map (entry: { inherit (entry) file; }) entries.right;
        directories = map (
          entry:
          lib.filterAttrs (
            name: _:
            lib.elem name [
              "directory"
              "user"
              "group"
              "mode"
            ]
          ) entry
        ) entries.wrong;
      }
    ) stores;

    fileSystems = lib.genAttrs (lib.attrValues stores ++ [ "/home" ]) (_: {
      neededForBoot = true;
    });

    # impermanence makes the parents of kept directories 0755, but systemd won't
    # start a service with `DynamicUser` unless this one is 0700
    systemd.tmpfiles.settings.impermanence."/var/lib/private".d = {
      user = "root";
      group = "root";
      mode = "0700";
    };

    system.preSwitchChecks.impermanence = lib.getExe checkHidden;

    environment.systemPackages = [
      copyState
      wipePreview
    ];

    boot.initrd.supportedFilesystems.btrfs = true;
    boot.initrd.systemd = {
      emergencyAccess = lib.mkIf cfg.trial true;

      # After 5 mount changes in a second, systemd holds off on new mounts until
      # the second is up. The wipe and the extra subvolumes go over that, which
      # stalls the boot.
      managerEnvironment.SYSTEMD_DEFAULT_MOUNT_RATE_LIMIT_BURST = "100";

      services.wipe-root = {
        description = "Start from an empty root filesystem";
        unitConfig = {
          DefaultDependencies = false;
          ConditionKernelCommandLine = "!impermanence.skip";
          # NOTE: Without `RemainAfterExit`, systemd started this again while it
          # left the initrd, and the script deleted the root that had just been
          # mounted. `RemainAfterExit` alone should prevent that, but losing the
          # root is bad enough to also check for a file that the script leaves
          # behind.
          ConditionPathExists = "!${ranFile}";
        };
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        requiredBy = [ "sysroot.mount" ];
        before = [ "sysroot.mount" ];
        requires = [ "${utils.escapeSystemdPath root.device}.device" ];
        after = [
          "${utils.escapeSystemdPath root.device}.device"
          # Resuming from hibernation has to come first
          "local-fs-pre.target"
        ];
        environment = {
          RAN_FILE = ranFile;
          DEVICE = root.device;
          ROOT_SUBVOLUME = rootSubvolume;
          TRIAL = lib.boolToString cfg.trial;
        };
        script = builtins.readFile ./wipe-root.bash;
      };
    };
  };
}
