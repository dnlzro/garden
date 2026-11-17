# Where each host's and user's generated keys live. Shared by the agenix and
# ssh-keys aspects, root-access, and the sapling installer. The leading
# underscore keeps import-tree from importing this file as a module.
{ rootPath }:
rec {
  hostsDir = rootPath + "/modules/hosts";
  usersDir = rootPath + "/modules/users";

  # Where a host's generated keys live, by host name. Each key has a `secret`
  # (encrypted with agenix) and a `pub` (plain text, written by the generator).
  hostKeys =
    host:
    let
      dir = hostsDir + "/${host}";
    in
    {
      age = {
        secret = dir + "/age-identity.age";
        pub = dir + "/age-identity.pub";
      };
      ssh = {
        secret = dir + "/ssh-host-key.age";
        pub = dir + "/ssh-host-key.pub";
      };
    };

  # Where a user's generated keys live, by user name. Same layout as hostKeys.
  userKeys =
    user:
    let
      dir = usersDir + "/${user}";
    in
    {
      age = {
        secret = dir + "/age-identity.age";
        pub = dir + "/age-identity.pub";
      };
      ssh = {
        secret = dir + "/ssh-key.age";
        pub = dir + "/ssh-key.pub";
      };
    };
}
