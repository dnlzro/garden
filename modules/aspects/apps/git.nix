{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      {
        config,
        identity,
        user,
        ...
      }:
      let
        inherit (builtins.head identity) name email;
      in
      {
        programs.git = {
          enable = true;

          settings.user = { inherit name email; };

          # Sign with the user's SSH key (see secrets.ssh-keys), and trust it
          # when verifying (e.g., `git log --show-signature`)
          signing = {
            format = "ssh";
            key = config.age.secrets.ssh-key.path;
            signByDefault = true;
            allowedSigners = "${email} ${builtins.readFile user.keys.ssh.pub}";
          };
        };

        programs.lazygit.enable = true;

        home.shellAliases.lg = "lazygit";
      };

    # Ignore Finder metadata files
    #
    # NOTE: jj reads these too, via git's global excludes file
    homeDarwin.programs.git.ignores = [
      ".DS_Store"
      "._*"
    ];
  };
}
