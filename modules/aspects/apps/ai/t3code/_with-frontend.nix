# Swaps the frontend of an already built T3 Code, so the app itself still comes
# from numtide's cache. Everything else is linked, not copied.
{
  frontend,
  makeBinaryWrapper,
  runCommand,
  t3code,
}:
let
  stock = t3code.unwrapped;
  patched =
    runCommand "t3code-with-frontend-${stock.version}"
      {
        outputs = [
          "out"
          "desktop"
        ];
        nativeBuildInputs = [ makeBinaryWrapper ];
        # What llm-agents' wrapper reads from the package it wraps
        passthru = {
          inherit (stock)
            appName
            hyprlandSnapShot
            kdeSnapShot
            pnpmDeps
            resourceMonitor
            src
            version
            ;
        };
        inherit (stock) meta;
      }
      ''
        old=${stock.desktop}/libexec/t3code
        new=$desktop/libexec/t3code
        test -f "$old/apps/server/dist/client/index.html"
        test -f ${frontend}/index.html

        # Links everything in folder $1 into $2, except the entry named $3
        linkExcept() {
          mkdir -p "$2"
          find "$1/" -mindepth 1 -maxdepth 1 ! -name "$3" -exec ln -s -t "$2" {} +
        }
        ln -s ${stock} "$out"
        linkExcept ${stock.desktop} "$desktop" "bin"
        rm "$desktop/libexec"
        linkExcept "$old" "$new" apps
        linkExcept "$old/apps/desktop" "$new/apps/desktop" dist-electron
        linkExcept "$old/apps/server" "$new/apps/server" dist
        linkExcept "$old/apps/server/dist" "$new/apps/server/dist" client
        ln -s ${frontend} "$new/apps/server/dist/client"

        # The app looks for its files relative to where this folder really is, so
        # a link would lead it back to the original frontend
        cp -r --no-preserve=mode "$old/apps/desktop/dist-electron" "$new/apps/desktop/"
        find "$new/apps/desktop/dist-electron" -name '*.map' -delete

        electron=$(grep -aoEm1 '${builtins.storeDir}/[a-z0-9]{32}-electron-[0-9.]+/bin/electron' \
          ${stock.desktop}/bin/t3code-desktop | head -n1)
        test -x "$electron"
        makeWrapper "$electron" "$desktop/bin/t3code-desktop" \
          --add-flags "$new/apps/desktop" \
          --inherit-argv0
      '';
in
t3code.override { t3code-unwrapped = patched; }
