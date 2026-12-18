{ aspectPath, lib, ... }:
let
  hostName = "eu.nixbuild.net";
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    description = ''
      Send `aarch64-linux` and `x86_64-linux` builds to nixbuild.net. The
      nix-daemon signs in as root with `ssh-key.age`, so add `ssh-key.pub` to
      your nixbuild.net account.
    '';

    os =
      { config, ... }:
      {
        age.secrets.nixbuild-ssh-key = {
          rekeyFile = ./ssh-key.age;
          generator.script = "ssh-key";
          settings.comment = "garden-nix-daemon";
        };

        programs.ssh.knownHosts.nixbuild = {
          hostNames = [ hostName ];
          publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPIQCZc54poJ8vqawd8TraNryQeJnvH1eLpIDgbiqymM";
        };

        # Each remote build opens its own SSH connection, which costs a second
        # or two to nixbuild.net. Share one connection instead, and keep it open
        # for a while after the last build finishes.
        programs.ssh.extraConfig = ''
          Host ${hostName}
            ServerAliveInterval 60
            IdentityFile ${config.age.secrets.nixbuild-ssh-key.path}
            ControlMaster auto
            ControlPath ~/.ssh/nixbuild-%C
            ControlPersist 10m
        '';

        nix = {
          distributedBuilds = true;
          buildMachines = [
            {
              inherit hostName;
              protocol = "ssh-ng";
              systems = [
                "aarch64-linux"
                "x86_64-linux"
              ];
              maxJobs = 100;
              supportedFeatures = [
                "benchmark"
                "big-parallel"
                "ca-derivations"
                "kvm"
                "nixos-test"
              ];
            }
          ];
          settings.builders-use-substitutes = true;
        };
      };

    # The ControlPath socket above lives in root's ~/.ssh, and SSH won't
    # create that folder itself, so make sure it exists
    darwin.system.activationScripts.postActivation.text = ''
      install -d -m 700 /var/root/.ssh
    '';
    nixos.systemd.tmpfiles.settings.nixbuild."/root/.ssh".d = {
      user = "root";
      group = "root";
      mode = "0700";
    };
  };
}
