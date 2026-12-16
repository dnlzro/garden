{ lib, rootPath, ... }:
let
  keyPair = dir: file: {
    secret = dir + "/${file}.age";
    pub = dir + "/${file}.pub";
  };

  keysOption =
    description: default:
    lib.mkOption {
      type = lib.types.raw;
      readOnly = true;
      inherit description default;
    };
in
{
  den.schema.host.imports = [
    (
      { config, ... }:
      let
        dir = rootPath + "/modules/hosts/${config.name}";
      in
      {
        options.keys = keysOption "This host's generated keys (see secrets.agenix)." {
          age = keyPair dir "age-identity";
          ssh = keyPair dir "ssh-host-key";
        };
      }
    )
  ];

  den.schema.user.imports = [
    (
      { config, ... }:
      let
        dir = rootPath + "/modules/users/${config.name}";
      in
      {
        options.keys = keysOption "This user's generated keys (see secrets.agenix)." {
          age = keyPair dir "age-identity";
          ssh = keyPair dir "ssh-key";
        };
      }
    )
  ];
}
