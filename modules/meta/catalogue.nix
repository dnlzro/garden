# The aspect catalogue: every aspect, with what it's for and the fields of any
# metadata it reads from other aspects, a page per Host showing which aspects it
# and each of its Users get, and a page of every setting. They're generated from
# the aspects' descriptions and the metadata's and settings' declarations, and
# written by `write-files` (the files generator), so `nix flake check` fails if
# they're out of date.
#
# The `aspect-descriptions` check fails if an aspect has no description.
# Hosts' and Users' aspects don't need one, and aren't in the catalogue.
#
# Only aspects and settings that this flake's own files define are listed,
# with the descriptions written there, so nothing from Pleasance (like a
# Private aspect's name) ends up in a generated file.
{
  config,
  den,
  garden,
  inputs,
  lib,
  options,
  ...
}:
let
  hosts = lib.sort (a: b: a.name < b.name) garden.hosts;

  definitions = import ./_catalogue/definitions.nix {
    inherit
      config
      den
      garden
      inputs
      lib
      options
      ;
  };
  markdown = import ./_catalogue/markdown.nix { inherit lib; };

  cataloguePage = import ./_catalogue/catalogue-page.nix {
    inherit
      definitions
      hosts
      lib
      markdown
      ;
  };
  hostPage = import ./_catalogue/host-page.nix { inherit definitions lib markdown; };
  rolesPage = import ./_catalogue/roles-page.nix {
    inherit
      definitions
      den
      hosts
      lib
      markdown
      ;
  };
  settingsPage = import ./_catalogue/settings-page.nix { inherit definitions lib markdown; };

  undescribed = lib.attrNames (
    lib.filterAttrs (_: aspect: aspect.description == null) definitions.aspects
  );
in
{
  perSystem =
    { pkgs, ... }:
    {
      files.file = {
        "docs/catalogue/README.md".text = cataloguePage;
        "docs/catalogue/roles.md".text = rolesPage;
        "docs/catalogue/settings.md".text = settingsPage;
      }
      // lib.listToAttrs (
        map (host: lib.nameValuePair "docs/catalogue/${host.name}.md" { text = hostPage host; }) hosts
      );

      checks.aspect-descriptions =
        lib.throwIf (undescribed != [ ])
          "These aspects have no description (give each one a `description`, saying what it's for):\n${lib.concatLines undescribed}"
          (pkgs.writeText "aspect-descriptions" "");
    };
}
