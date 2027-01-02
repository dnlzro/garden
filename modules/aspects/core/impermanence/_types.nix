# What `persist`, `cache`, and `ephemeral` accept. The Den attributes in
# ./default.nix and the options in ./_module.nix share these, since ./_test.nix
# tries the module without Den.
{ lib }:
let
  inherit (lib) mkOption types;
in
rec {
  absolutePath = types.strMatching "/.+" // {
    description = "absolute path";
  };

  # A bare path is short for `{ directory = <path>; }`
  entryType = types.coercedTo absolutePath (directory: { inherit directory; }) (
    types.submodule {
      options = {
        directory = mkOption {
          type = types.nullOr absolutePath;
          default = null;
          description = "A directory to keep. Set either this or `file`.";
        };
        file = mkOption {
          type = types.nullOr absolutePath;
          default = null;
          description = ''
            A file to keep. Prefer keeping its whole directory: a program that
            saves by replacing the file can't replace one that's kept on its
            own.
          '';
        };
        user = mkOption {
          type = types.str;
          default = "root";
          description = "Who owns the directory when it's first made.";
        };
        group = mkOption {
          type = types.str;
          default = "root";
          description = "The directory's group when it's first made.";
        };
        mode = mkOption {
          type = types.str;
          default = "0755";
          description = "The directory's permissions when it's first made.";
        };
      };
    }
  );
}
