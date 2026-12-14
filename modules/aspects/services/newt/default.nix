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
      # Pangolin's format: 15 lowercase letters and digits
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
            # Pangolin's format: 48 characters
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
