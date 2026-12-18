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

    Each app aspect declares what it can open under `file-types` (see the
    `fileTypes` option below for its fields):

      den.aspects.apps.foo = {
        file-types = { pkgs, ... }: {
          app = "''${pkgs.foo}/Applications/Foo.app";
          extensions = [ "md" "json" ];
          utis = [ "public.plain-text" ];
          schemes = [ "foo" ];
        };
      };

    Then, point this aspect at the aspects that should become handlers:

      den.aspects.my-user.includes = [
        (den.aspects.macos.file-handlers [
          den.aspects.apps.foo
          den.aspects.apps.bar
        ])
      ];

    When two aspects declare the same file types, the earlier aspect wins.

    macOS asks for confirmation once per changed type or scheme. Extensions that
    no app declares a type for are set by extension, without a dialog. Any
    unchanged associations are skipped.

    Other registered copies of each app (same bundle ID) are unregistered, so
    defaults open the copy given in `app`.

    This aspect only selects; it doesn't include the app aspects themselves.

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
  # Separate records let "earlier aspect wins" apply to each type on its own,
  # so an app can lose one type to another app and still keep the rest.
  toHandlers =
    entry:
    lib.concatMap (
      flag:
      map (value: {
        inherit (entry) app;
        inherit flag value;
      }) entry.${flag}
    ) flags;

  flags = [
    "extensions"
    "utis"
    "schemes"
  ];

  fileTypes = garden.lib.readAspectMetadata {
    selector = "file-handlers";
    key = "file-types";
    option = lib.mkOption {
      description = ''
        What an app aspect's app can open, as a function called with only
        `pkgs`, `inputs'`, and `self'`.
      '';
      type = lib.types.submodule {
        options = {
          app = lib.mkOption {
            type = lib.types.str;
            description = ''
              The app to open these with: an `.app` path, or a bundle ID for
              apps installed outside Nix.
            '';
          };
          extensions = lib.mkOption {
            type = with lib.types; listOf str;
            default = [ ];
            example = [
              "md"
              "json"
            ];
            description = "File name extensions, without the leading dot.";
          };
          utis = lib.mkOption {
            type = with lib.types; listOf str;
            default = [ ];
            example = [ "public.plain-text" ];
            description = ''
              Uniform type identifiers (see
              https://developer.apple.com/documentation/uniformtypeidentifiers/system-declared-uniform-type-identifiers).
            '';
          };
          schemes = lib.mkOption {
            type = with lib.types; listOf str;
            default = [ ];
            example = [ "https" ];
            description = "URL schemes, without the `:`.";
          };
        };
      };
    };
  };
in
{
  # App aspects carry `file-types` as metadata. Reserving it stops Den from
  # dispatching it as a class or nested aspect; the selector below reads it
  # instead, and checks it against `fileTypes`.
  den.reservedKeys = [ "file-types" ];

  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    __functor = _self: apps: {
      name = "file-handlers(${lib.concatMapStringsSep "," nameOfAspect apps})";

      homeDarwin =
        {
          lib,
          pkgs,
          inputs',
          self',
          ...
        }:
        let
          # NOTE: listToAttrs keeps only the first occurrence of a name, so
          # earlier aspects win.
          handlers = builtins.attrValues (
            builtins.listToAttrs (
              map (h: lib.nameValuePair "${h.flag}/${h.value}" h) (
                lib.concatMap (app: toHandlers (fileTypes app { inherit pkgs inputs' self'; })) apps
              )
            )
          );

          byApp = lib.groupBy (h: builtins.unsafeDiscardStringContext h.app) handlers;

          # dutix prints its JSON report on stdout and its warnings on stderr,
          # so only the report is collected.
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
