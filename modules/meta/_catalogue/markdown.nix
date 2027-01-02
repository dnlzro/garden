# Renders aspects and options as Markdown
{ lib }:
rec {
  # The first paragraph of a description, on one line, to fit in a table
  summary =
    aspect:
    lib.replaceStrings [ "|" ] [ "\\|" ] (
      lib.concatStringsSep " " (
        map lib.trim (
          lib.splitString "\n" (lib.head (lib.splitString "\n\n" (lib.trim aspect.description)))
        )
      )
    );

  header = ''
    <!-- DO-NOT-EDIT. This file was generated from Nix (see modules/meta/catalogue.nix). -->
    <!-- Use `nix run .#write-files` to regenerate it. -->
  '';

  # From docs/catalogue/
  link = aspect: "[`${aspect.name}`](../../${aspect.file})";

  descriptionOf =
    option: lib.trim (option.description.text or option.description or "No description yet.");

  # Text on one line, to fit in a table
  oneLine =
    text:
    lib.replaceStrings [ "|" ] [ "\\|" ] (
      lib.concatStringsSep " " (lib.filter (line: line != "") (map lib.trim (lib.splitString "\n" text)))
    );

  # An option's default or example, as Markdown
  render =
    value:
    if value._type or null == "literalMD" then
      value.text
    else if value._type or null == "literalExpression" then
      "`${value.text}`"
    else
      "`${lib.generators.toPretty { multiline = false; } value}`";

  defaultOf =
    option:
    if option ? defaultText then
      render option.defaultText
    else if option ? default then
      render option.default
    else
      "none, required";
}
