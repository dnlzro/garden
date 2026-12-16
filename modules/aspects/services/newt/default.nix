{
  aspectPath,
  garden,
  lib,
  rootPath,
  ...
}:
let
  hostAspect =
    { host, ... }:
    let
      hostDir = rootPath + "/modules/hosts/${host.name}";
      envFile = hostDir + "/newt-env.age";
      newtId = builtins.substring 0 15 (builtins.hashString "sha256" "newt-${host.name}");
    in
    {
      name = "services/newt/${host.name}";

      pangolin-sites = {
        inherit (host) name;
        inherit newtId;
        secretRekeyFile = envFile;
      };

      nixos =
        { config, ... }:
        {
          services.newt = {
            enable = lib.mkDefault true;
            settings = {
              endpoint = "https://${garden.domains.anonymous.pangolin}";
              id = newtId;
            };
            environmentFile = config.age.secrets.newt-env.path;
          };

          age.secrets.newt-env = {
            rekeyFile = envFile;
            # 48 characters, like the secrets Pangolin makes
            generator.script =
              { pkgs, ... }:
              ''
                echo "NEWT_SECRET=$(${lib.getExe pkgs.openssl} rand -hex 24)"
              '';
          };
        };
    };
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    includes = [ hostAspect ];
  };
}
