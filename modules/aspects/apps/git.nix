{ aspectPath, lib, ... }:
let
  description = ''
    Git, with the user's identity, commits signed with their SSH key, and lazygit
    (`lg`). On macOS, it also ignores Finder's metadata files.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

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

    # Finder metadata files. jj reads these too, via git's global excludes file.
    homeDarwin.programs.git.ignores = [
      ".DS_Store"
      "._*"
    ];
  };
}
