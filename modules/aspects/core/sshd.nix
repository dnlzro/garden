# Enable key-only root SSH access
#
# NOTE: Who may log in is up to the host; see core.root-access
{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
    nixos = {
      services.openssh = {
        enable = true;
        settings = {
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
          PermitRootLogin = "prohibit-password";
        };
      };
    };
  };
}
