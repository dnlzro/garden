{
  aspectPath,
  garden,
  lib,
  ...
}:
let
  description = ''
    Trust GitHub's SSH host keys (see garden.githubHostKeys), so fetching from
    GitHub over SSH never stops at a prompt about an unknown host.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    os.programs.ssh.knownHosts = lib.mapAttrs' (
      type: publicKey:
      lib.nameValuePair "github.com-${type}" {
        hostNames = [ "github.com" ];
        inherit publicKey;
      }
    ) garden.githubHostKeys;
  };
}
