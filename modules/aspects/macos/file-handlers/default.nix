{
  aspectPath,
  garden,
  lib,
  ...
}:
let
  inherit (garden.lib) nameOfAspect;

  description = ''
    Makes the given aspects the macOS default handlers for the file types they
    support.

    Each app aspect declares what it can open under `file-types`:

      den.aspects.apps.foo = {
        file-types = { pkgs, ... }: {
          app = "''${pkgs.foo}/Applications/Foo.app";
          extensions = [ "md" "json" ];
          utis = [ "public.plain-text" ];
          schemes = [ "foo" ];
        };
      };

    `app` is an .app path, or a bundle ID (for apps installed outside Nix).
    `utis` are uniform type identifiers (see https://developer.apple.com/documentation/uniformtypeidentifiers/system-declared-uniform-type-identifiers).

    Then, point this aspect at the aspects that should become handlers:

      den.aspects.my-user.includes = [
        (den.aspects.macos.file-handlers [
          den.aspects.apps.foo
          den.aspects.apps.bar
        ])
      ];

    When two aspects declare the same file types, the earlier aspect wins.

    macOS asks for confirmation once per changed type or scheme. Extensions
    that no app declares a type for are set by extension, without a dialog.
    Any unchanged associations are skipped.

    Other registered copies of each app (same bundle ID) are unregistered, so
    defaults open the copy specified.

    Note: This aspect only selects; it does not include the app aspects
    themselves.

    Associations are set using dutix (https://github.com/jackchuka/dutix).
  '';

  # Split a file-types entry into one { app, flag, value } record per
  # extension, UTI, or scheme, e.g.
  #
  #   { app = "Foo.app"; extensions = [ "md" "json" ]; }
  #
  # becomes
  #
  #   [ { app = "Foo.app"; flag = "extensions"; value = "md"; }
  #     { app = "Foo.app"; flag = "extensions"; value = "json"; } ]
  #
  # Separate records let "earlier aspect wins" apply to each type on its own.
  # i.e., an app can lose one type to another app, but still keep the rest.
  toHandlers =
    entry:
    let
      inherit (checkEntry entry) app;
    in
    # Forced first, so an entry whose only lists are misspelled still fails
    builtins.seq app (
      lib.concatMap (flag: map (value: { inherit app flag value; }) (entry.${flag} or [ ])) flags
    );

  flags = [
    "extensions"
    "utis"
    "schemes"
  ];

  # Check an entry's shape, so that a typo (e.g., `uti`) fails instead of being
  # silently ignored.
  #
  # NOTE: Entries are checked here, after Den has resolved them, so the error
  # names the app rather than its aspect. Den only resolves plain functions, so
  # wrapping each aspect's `file-types` to check it earlier doesn't work.
  checkEntry =
    entry:
    let
      keys = builtins.attrNames entry;
      unknown = builtins.attrNames (removeAttrs entry ([ "app" ] ++ flags));
    in
    if !(entry ? app) then
      throw "file-handlers: a file-types entry is missing `app` (it has ${lib.concatStringsSep ", " keys})"
    else if unknown != [ ] then
      throw "file-handlers: file-types for ${entry.app} has unknown keys: ${lib.concatStringsSep ", " unknown} (expected app, ${lib.concatStringsSep ", " flags})"
    else
      entry;
in
{
  # App aspects carry `file-types` as plain metadata
  #
  # NOTE: Den doesn't process it automatically. Instead, the selector below
  # reads it from the aspects it's given.
  den.reservedKeys = [ "file-types" ];

  den.quirks.handled-file-types.description = ''
    The `file-types` of the aspects selected by macos.file-handlers, in order.
  '';

  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    __functor = _self: apps: {
      name = "file-handlers(${lib.concatMapStringsSep "," nameOfAspect apps})";

      handled-file-types = map (
        app: app.file-types or (throw "file-handlers: ${nameOfAspect app} does not declare `file-types`")
      ) apps;

      homeDarwin =
        {
          handled-file-types,
          lib,
          pkgs,
          self',
          ...
        }:
        let
          entries = lib.flatten handled-file-types;

          # NOTE: listToAttrs keeps only the first occurrence of a name, so
          # earlier aspects win
          handlers = builtins.attrValues (
            builtins.listToAttrs (
              map (h: lib.nameValuePair "${h.flag}/${h.value}" h) (lib.concatMap toHandlers entries)
            )
          );

          byApp = lib.groupBy (h: builtins.unsafeDiscardStringContext h.app) handlers;

          # Collect each app's JSON report, while allowing dutix's own warnings
          # go to stderr
          setApp =
            _: group:
            let
              inherit ((builtins.head group)) app;
              flagArgs = lib.concatLists (
                lib.mapAttrsToList (flag: hs: [
                  "--${flag}"
                  (lib.concatMapStringsSep "," (h: h.value) hs)
                ]) (lib.groupBy (h: h.flag) group)
              );
            in
            ''
              if report=$(run ${lib.getExe self'.packages.dutix} --output json set ${
                lib.escapeShellArgs (
                  [ app ]
                  ++ flagArgs
                  ++ [
                    "--prune-others"
                    "--yes"
                  ]
                )
              }); then
                fileHandlersReports+="$report"$'\n'
              else
                warnEcho ${lib.escapeShellArg "file-handlers: dutix failed for ${app}"}
              fi
            '';
        in
        {
          home.activation.file-handlers = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
            fileHandlersReports=""
            ${lib.concatStrings (lib.mapAttrsToList setApp byApp)}
            if [[ -v DRY_RUN ]]; then
              printf '%s' "$fileHandlersReports"
            elif [[ -n $fileHandlersReports ]]; then
              if lines=$(${lib.getExe pkgs.jq} -rs -f ${./summary.jq} <<<"$fileHandlersReports"); then
                {
                  IFS= read -r line && [[ -n $line ]] && echo "$line"
                  while IFS= read -r line; do warnEcho "$line"; done
                } <<<"$lines"
              else
                warnEcho "file-handlers: could not summarize the dutix reports"
              fi
            fi
          '';
        };
    };
  };
}
