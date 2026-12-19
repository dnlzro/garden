# Values that only Pleasance knows, kept out of the files that `write-files`
# (the files generator) writes into this public repo.
#
# Every file it writes from text, like the aspect catalogue (../catalogue.nix),
# has each private value swapped for a placeholder first, like
# `<anonymous domain>`. That covers text that copies a value from Pleasance,
# like a description that reads a service's domain. The `private-values` check
# fails if a generated file still has one (say, one written as JSON), without
# saying which value.
{
  config,
  inputs,
  lib,
  options,
  ...
}:
let
  root = "${inputs.self.outPath}/";

  # Domains whose every definition is in this flake's own files. Every other
  # domain, like `anonymous`, is Pleasance's.
  publicDomains =
    let
      namesIn = defs: lib.unique (lib.concatMap (def: lib.attrNames def.value) defs);
      defs = lib.partition (
        def: lib.hasPrefix root def.file
      ) options.garden.domains.definitionsWithLocations;
    in
    lib.subtractLists (namesIn defs.wrong) (namesIn defs.right);

  redact = lib.replaceStrings (map (value: value.value) values) (
    map (value: "<${value.name}>") values
  );

  # Longest first, so a value inside another one doesn't break it up
  values = lib.sort (a: b: lib.stringLength a.value > lib.stringLength b.value) (
    lib.mapAttrsToList lib.nameValuePair (
      lib.filterAttrs (_: value: value != "") config.garden.privateValues
    )
  );
in
{
  options.garden.privateValues = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = { };
    example."anonymous domain" = "example.com";
    description = ''
      Values that only Pleasance knows, by what they are. In every file that
      `write-files` writes from text, each one is replaced with its name in
      angle brackets, and the `private-values` check fails if any file it
      writes still has one.
    '';
  };

  config = {
    # Each private domain itself, which every one of its services' names ends in
    garden.privateValues = lib.optionalAttrs config.garden.optionalInputs.pleasance.available (
      lib.mapAttrs' (name: domain: lib.nameValuePair "${name} domain" domain."@") (
        removeAttrs config.garden.domains publicDomains
      )
    );

    perSystem =
      { config, pkgs, ... }:
      lib.optionalAttrs (inputs ? files) {
        # Extends the files generator's own option, so each file written from
        # text is written redacted
        options.files.file = lib.mkOption {
          type = lib.types.attrsOf (
            lib.types.submodule (
              { name, config, ... }:
              {
                config.source = lib.mkIf (config.text != null) (
                  lib.mkForce (pkgs.writeText name (redact config.text))
                );
              }
            )
          );
        };

        config.checks.private-values =
          pkgs.runCommandLocal "private-values"
            {
              # One per line, in a file, so they're never in the log
              values = lib.concatLines (map (value: value.value) values);
              passAsFile = [ "values" ];
            }
            ''
              leaks=0
              ${lib.concatMapStrings (file: ''
                status=0
                grep -qFf "$valuesPath" ${file.drv} || status=$?
                case $status in
                  0)
                    echo ${lib.escapeShellArg "${file.path} has a private value from Pleasance in it (see modules/meta/garden/private-values.nix)."}
                    leaks=1
                    ;;
                  1) ;;
                  *) exit "$status" ;;
                esac
              '') config.files.files}
              if [ "$leaks" = 1 ]; then
                exit 1
              fi
              touch "$out"
            '';
      };
  };
}
