{ den, ... }: {
  den.aspects.roles.default = {
    includes = with den.aspects; [
      core.nix
      core.nixpkgs

      macos.hushlogin
      macos.link-apps
      macos.pared
      macos.touchid-auth
    ];
  };
}
