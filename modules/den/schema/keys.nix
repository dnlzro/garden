# Where each host's and user's secret files live, and the keys generated
# among them. Aspects ask for a file here instead of building its path from
# the repo's layout:
#
#   age.secrets.my-token.rekeyFile = host.secrets.file "my-token";
{
  den,
  garden,
  lib,
  rootPath,
  ...
}:
let
  secretsIn = directory: rekeyedName: {
    inherit directory;
    file = name: directory + "/${name}.age";
    rekeyed = rootPath + "/.secrets/rekeyed/${rekeyedName}";
  };

  keyPair = secrets: name: {
    secret = secrets.file name;
    pub = secrets.directory + "/${name}.pub";
  };

  readOnly =
    description: default:
    lib.mkOption {
      type = lib.types.raw;
      readOnly = true;
      inherit description default;
    };

  secretsDescription = kind: rekeyedFor: ''
    Where this ${kind}'s secret files live:

    - `directory`, where its source secrets are.
    - `file "<name>"`, the path to `<name>.age` there (e.g., for
      `age.secrets.<name>.rekeyFile`).
    - `rekeyed`, where `agenix rekey` keeps the copies it re-encrypts for
      ${rekeyedFor} (see secrets.agenix).
  '';
in
{
  den.schema.host.imports = [
    (
      { config, ... }:
      {
        options.secrets = readOnly (secretsDescription "host" "this host") (
          secretsIn (rootPath + "/modules/hosts/${config.name}") config.name
        );

        options.keys =
          readOnly
            ''
              This host's generated keys, among its secrets (see secrets.agenix).
              `age.path` is where its agenix identity is installed on the host.
            ''
            {
              age = keyPair config.secrets "age-identity" // {
                # agenix decrypts secrets before impermanence mounts any kept file,
                # so it reads the identity straight from `/persist`
                path =
                  lib.optionalString (
                    config.class == "nixos" && config.hasAspect den.aspects.core.impermanence
                  ) "/persist"
                  + garden.agenix.identityPath;
              };
              ssh = keyPair config.secrets "ssh-host-key";
            };
      }
    )
  ];

  den.schema.user.imports = [
    (
      { config, host, ... }:
      {
        options.secrets = readOnly (secretsDescription "user" "this user on this host") (
          secretsIn (rootPath + "/modules/users/${config.name}") "${config.userName}-at-${host.name}"
        );

        options.keys = readOnly "This user's generated keys, among its secrets (see secrets.agenix)." {
          age = keyPair config.secrets "age-identity";
          ssh = keyPair config.secrets "ssh-key";
        };
      }
    )
  ];
}
