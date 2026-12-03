{ den, ... }: {
  den.aspects.darwin.homebrew.user-group = {
    darwin =
      { config, pkgs, ... }:
      let
        name = config.homebrew.user;
        id = 420; # (づ￣ 3￣)y-~~ *cough cough*
      in
      {
        users = {
          # Configure user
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

          # Configure group
          knownGroups = [ name ];
          groups.${name} = {
            description = "Homebrew Group";
            gid = id;
            members = [ name ];
          };
        };

        # Disable sudo prompt for Homebrew user
        #
        # NOTE: I don't think this compromises on security because it's not
        # possible to interactively login as the Homebrew user. i.e., the only
        # way to use the account in the first place is via `sudo`, so there's no
        # point in prompting for a password again.
        security.sudo.extraConfig = ''
          ${name}	ALL=(ALL) NOPASSWD:ALL
        '';
      };
  };

  den.aspects.darwin.homebrew.includes = [ den.aspects.darwin.homebrew.user-group ];
}
