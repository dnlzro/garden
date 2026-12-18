{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
    description = ''
      Lets you approve `sudo` with Touch ID instead of your password, including
      inside tmux and screen.
    '';

    darwin = {
      security.pam.services.sudo_local = {
        touchIdAuth = true;
        reattach = true;
      };
    };
  };
}
