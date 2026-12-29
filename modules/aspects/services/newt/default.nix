{
  garden,
  lib,
  ...
}:
let
  hostAspect =
    { host, ... }:
    let
      envFile = host.secrets.file "newt-env";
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
  den.aspects.services.newt = {
    description = ''
      Runs Newt, which joins this host to Pangolin as a site, so Pangolin can
      reach the services the host lists in `pangolin-resources`.

      To set up a new host, from the devshell, run `agenix generate`, then
      `agenix rekey`. Then deploy Pangolin's host, which creates the site with
      the same secret.
    '';

    # The service has a dynamic user, so this is where its state really is
    cache = "/var/lib/private/newt";

    includes = [ hostAspect ];
  };
}
