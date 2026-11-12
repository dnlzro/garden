{ den, ... }: {
  den.aspects.roles.default = {
    includes = with den.aspects; [
      core.nix
      core.nixpkgs

      macos.gitignore
      macos.hushlogin
      macos.link-apps
      macos.pared
      macos.touchid-auth
    ];
  };
}
