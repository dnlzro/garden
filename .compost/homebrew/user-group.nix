{ den, ... }: {
  den.aspects.darwin.homebrew.user-group = {
    darwin =
      { config, pkgs, ... }:
      let
        name = config.homebrew.user;
        id = 420;
      in
      {
        users = {
          knownUsers = [ name ];
          users.${name} = {
            description = "Homebrew User";
            uid = id;
            gid = id;
            createHome = true;
            home = "/var/lib/homebrew";
            # NOTE: Default shell is `null` (no shell), which breaks things
            shell = pkgs.bash;
          };

          knownGroups = [ name ];
          groups.${name} = {
            description = "Homebrew Group";
            gid = id;
            members = [ name ];
          };
        };

        # NOTE: Nobody can log in as the Homebrew user interactively, so `sudo`
        # is the only way to use the account, and a second password prompt adds
        # no security.
        security.sudo.extraConfig = ''
          ${name}	ALL=(ALL) NOPASSWD:ALL
        '';
      };
  };

  den.aspects.darwin.homebrew.includes = [ den.aspects.darwin.homebrew.user-group ];
}
