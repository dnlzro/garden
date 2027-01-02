# The settings page: every setting that this flake's own files declare, so
# Pleasance's are left out. The ones on a Host's or User's own aspect are too,
# since the catalogue doesn't cover those aspects.
{
  definitions,
  lib,
  markdown,
}:
let
  inherit (definitions) contentsOf root;
  inherit (markdown) defaultOf header render;

  # An aspect's `settings` can be a module, like `{ options = …; }`
  optionsOf = raw: if raw ? options || raw ? config || raw ? imports then raw.options or { } else raw;

  # Every option in an aspect's settings, as `{ path; option; }`
  settingsIn =
    path: value:
    if value._type or null == "option" then
      [
        {
          inherit path;
          option = value;
        }
      ]
    else if builtins.isAttrs value then
      lib.concatLists (lib.mapAttrsToList (k: settingsIn (path ++ [ k ])) value)
    else
      [ ];

  settings = lib.sort (a: b: a.name < b.name) (
    lib.concatMap (
      def:
      map (setting: {
        inherit (setting) option;
        inherit (def) file;
        name = lib.concatStringsSep "." setting.path;
        aspectName = lib.concatStringsSep "." def.path;
        text = builtins.readFile (root + def.file);
      }) (lib.concatMap (value: settingsIn def.path (optionsOf value)) (contentsOf def.settings))
    ) definitions.definitions
  );

  # Hosts and Users share one settings type, so whether a setting is a Host's
  # or a User's isn't in it. It's in the aspect: which of
  # `host.settings.<aspect>` and `user.settings.<aspect>` its file reads.
  setOn =
    setting:
    let
      reads =
        entity:
        lib.any (end: lib.hasInfix "${entity}.settings.${setting.aspectName}${end}" setting.text) [
          "."
          ")"
          ";"
          " "
          "\n"
        ];
    in
    if reads "host" && reads "user" then
      "Host and User"
    else if reads "host" then
      "Host"
    else if reads "user" then
      "User"
    else
      "Host or User";

  # GitHub's anchor for a setting's heading
  anchor = setting: lib.toLower (lib.replaceStrings [ "." ] [ "" ] setting.name);
in
''
  ${header}
  # Settings

  Every [setting](../../README.md#how-a-host-is-composed) that this flake's aspects declare. A Host setting goes under `den.hosts.<system>.<host>.settings`, and a User setting under `den.users.<user>.settings`, at the setting's path. Hosts and Users share one settings type, so whether a setting is a Host's or a User's comes from its aspect: whether it reads it from `host.settings` or `user.settings`.

  This page is generated from the settings' declarations (see [`modules/meta/catalogue.nix`](../../modules/meta/catalogue.nix)), so edit those, not this. The [aspect catalogue](README.md) lists the aspects themselves.

  | Setting | Set on | Default |
  | ------- | ------ | ------- |
  ${lib.concatMapStringsSep "\n" (
    setting:
    "| [`${setting.name}`](#${anchor setting}) | ${setOn setting} | ${
      lib.replaceStrings [ "|" ] [ "\\|" ] (defaultOf setting.option)
    } |"
  ) settings}
  ${lib.concatMapStrings (setting: ''

    ## `${setting.name}`

    A ${setOn setting} setting, from [`${setting.aspectName}`](../../${setting.file}).

    - Type: `${setting.option.type.description}`
    - Default: ${defaultOf setting.option}
    ${lib.optionalString (setting.option ? example) "- Example: ${render setting.option.example}\n"}
    ${lib.trim (setting.option.description.text or setting.option.description or "No description yet.")}
  '') settings}''
