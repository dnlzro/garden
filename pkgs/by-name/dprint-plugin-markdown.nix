# NOTE: nixpkgs has this plugin, but at 0.20.0, which predates the
# `table.cellPadding` setting in ../../modules/meta/treefmt.nix. Like
# ./dprint-plugin-shuck.nix, this is `dprint-plugins.mkDprintPlugin` written out,
# so nix-update can edit `version` and `src`.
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
  pname = "dprint-plugin-markdown";
  version = "0.31.1";

  src = fetchurl {
    url = "https://plugins.dprint.dev/markdown-${finalAttrs.version}.wasm";
    hash = "sha256-YCXotE1SmrNLvapnY9gXkgtRYQbJ7Jne0rZHvz/4f1M=";
  };

  dontUnpack = true;

  buildPhase = ''
    mkdir -p $out
    cp $src $out/plugin.wasm
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [
    dprint
    writableTmpDirAsHomeHook
  ];
  installCheckPhase = ''
    runHook preInstallCheck
    mkdir empty && cd empty
    dprint check --allow-no-files --config-discovery=false --plugins "$out/plugin.wasm"
    runHook postInstallCheck
  '';

  passthru = {
    updateUrl = "https://plugins.dprint.dev/dprint/markdown/latest.json";

    # nix-update can't discover versions from plugins.dprint.dev itself, so
    # look up the latest one and hand it over
    updateScript = lib.getExe (writeShellApplication {
      name = "update-dprint-plugin-markdown";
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
      configKey = "markdown";
      configExcludes = [ ];
      fileExtensions = [ "md" ];
    };
  };

  meta = {
    description = "Markdown code formatter as a dprint WASM plugin";
    homepage = "https://github.com/dprint/dprint-plugin-markdown";
    license = lib.licenses.mit;
    maintainers = [ ];
  };
})
