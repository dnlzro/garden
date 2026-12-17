{
  common-updater-scripts,
  curl,
  fetchurl,
  jq,
  lib,
  stdenvNoCC,
  writeShellScript,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "pocket-id-bin";
  version = "3.2.0";

  src =
    finalAttrs.passthru.sources.${stdenvNoCC.hostPlatform.system}
      or (throw "pocket-id-bin: unsupported system ${stdenvNoCC.hostPlatform.system}");

  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 "$src" "$out/bin/pocket-id"
    runHook postInstall
  '';

  passthru = {
    sources = {
      aarch64-linux = fetchurl {
        url = "https://github.com/pocket-id/pocket-id/releases/download/v${finalAttrs.version}/pocket-id_linux_arm64";
        hash = "sha256-FlCgMYIPEMx+R+amsisQuIz6sCyhgQuKDDz6wdgil28=";
      };
      x86_64-linux = fetchurl {
        url = "https://github.com/pocket-id/pocket-id/releases/download/v${finalAttrs.version}/pocket-id_linux_amd64";
        hash = "sha256-hSdhlWz/YU2hhSWzlb41g9oKgz0+ujL/HmLnm3YKi2o=";
      };
    };

    updateScript = writeShellScript "update-pocket-id-bin" ''
      set -euo pipefail
      export PATH="${
        lib.makeBinPath [
          common-updater-scripts
          curl
          jq
        ]
      }:$PATH"
      new_version=$(curl --fail --silent --show-error https://api.github.com/repos/pocket-id/pocket-id/releases/latest | jq --raw-output '.tag_name | ltrimstr("v")')
      if [[ ${finalAttrs.version} == "$new_version" ]]; then
        echo "pocket-id-bin is already at the latest version, $new_version"
        exit 0
      fi
      for platform in ${lib.escapeShellArgs finalAttrs.meta.platforms}; do
        update-source-version pocket-id-bin "$new_version" --ignore-same-version \
          --source-key="sources.$platform" --system=x86_64-linux
      done
    '';
  };

  meta = {
    description = "OIDC provider with passkeys support";
    homepage = "https://pocket-id.org";
    changelog = "https://github.com/pocket-id/pocket-id/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.bsd2;
    mainProgram = "pocket-id";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = builtins.attrNames finalAttrs.passthru.sources;
  };
})
