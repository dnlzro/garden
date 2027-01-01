# T3 Code's web frontend with diffs you can edit in place, from the `diff-editing`
# branch of a fork. See docs/t3code.md for how to release a new version.
{
  fetchzip,
  lib,
  nix-update-script,
  stdenvNoCC,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "t3code-web";
  # The version of T3 Code it's for, then our own revision
  version = "0.1.18.2";

  src = fetchzip {
    url = "https://github.com/dnlzro/t3code/releases/download/web-${finalAttrs.version}/web.tar.gz";
    hash = "sha256-YZZ5QBBJgRqVz9rIfMlhHAvaFYwSUMHDsveVz4988wE=";
    stripRoot = false;
  };

  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    ln -s "$src" "$out"
    runHook postInstall
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--use-github-releases"
      "--version-regex"
      "web-(.*)"
    ];
  };

  meta = {
    description = "Unofficial build of T3 Code's web frontend, with editable diffs";
    homepage = "https://github.com/dnlzro/t3code";
    license = lib.licenses.mit;
    platforms = lib.platforms.all;
  };
})
