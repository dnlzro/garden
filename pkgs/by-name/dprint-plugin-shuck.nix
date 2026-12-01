# Same shape as nixpkgs' dprint-plugins.mkDprintPlugin, but defined here
# manually so that `version`/`src` live in this file and the updateScript can
# update it
#
# TODO: Consider packaging upstream
{
  curl,
  dprint,
  fetchurl,
  jq,
  lib,
  nix-update,
  stdenvNoCC,
  writableTmpDirAsHomeHook,
  writeShellApplication,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "dprint-plugin-shuck";
  version = "0.2.8";

  src = fetchurl {
    url = "https://plugins.dprint.dev/shuck-${finalAttrs.version}.wasm";
    hash = "sha256-6AvsAxa7uqvFpCHVFnZFt1Jh+bEBmkhoobGvbKz2W00=";
  };

  dontUnpack = true;

  # dprint wants plugin paths ending in .wasm, which the store path can't do
  buildPhase = ''
    mkdir -p $out
    cp $src $out/plugin.wasm
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [
    dprint
    writableTmpDirAsHomeHook
  ];
  # Catch schema mismatches between the plugin and dprint
  installCheckPhase = ''
    runHook preInstallCheck
    mkdir empty && cd empty
    dprint check --allow-no-files --config-discovery=false --plugins "$out/plugin.wasm"
    runHook postInstallCheck
  '';

  passthru = {
    updateUrl = "https://plugins.dprint.dev/dprint/shuck/latest.json";

    # nix-update can't discover versions from plugins.dprint.dev itself, so
    # look up the latest one and hand it over
    updateScript = lib.getExe (writeShellApplication {
      name = "update-dprint-plugin-shuck";
      runtimeInputs = [
        curl
        jq
        nix-update
      ];
      text = ''
        version=$(curl -fsSL ${lib.escapeShellArg finalAttrs.passthru.updateUrl} | jq -r .version)
        nix-update --flake --version "$version" "''${UPDATE_NIX_ATTR_PATH:-${finalAttrs.pname}}"
      '';
    });

    initConfig = {
      configKey = "shuck";
      configExcludes = [ ];
      fileExtensions = [
        "sh"
        "bash"
        "zsh"
        "ksh"
        "mksh"
        "dash"
        "bats"
      ];
      fileNames = [
        ".envrc"
        ".bashrc"
        ".bash_profile"
        ".bash_aliases"
        ".bash_login"
        ".bash_logout"
        ".profile"
        ".zshrc"
        ".zshenv"
        ".zprofile"
        ".zlogin"
        ".zlogout"
      ];
    };
  };

  meta = {
    description = "Shell script formatter (shuck-formatter) as a dprint WASM plugin";
    license = lib.licenses.mit;
    maintainers = [ ];
  };
})
