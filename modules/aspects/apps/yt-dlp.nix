{ aspectPath, lib, ... }:
let
  description = ''
    yt-dlp (`yt`), with the bgutil PO token provider so YouTube downloads keep
    working, and defaults that embed metadata, chapters and thumbnails.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager =
      { pkgs, ... }:
      let
        bgutilPlugin = pkgs.python3Packages.bgutil-ytdlp-pot-provider;
        ytDlpWithBgutil = pkgs.symlinkJoin {
          name = "yt-dlp-with-bgutil-pot-provider";
          paths = [ pkgs.yt-dlp ];
          nativeBuildInputs = [ pkgs.makeWrapper ];
          postBuild = ''
            wrapProgram $out/bin/yt-dlp \
              --prefix PYTHONPATH : "${bgutilPlugin}/${pkgs.python3.sitePackages}" \
              --prefix PATH : "${
                lib.makeBinPath [
                  pkgs.nodejs
                  pkgs.deno
                ]
              }"
          '';
        };
      in
      {
        programs.yt-dlp = {
          enable = true;
          package = ytDlpWithBgutil;
          settings = {
            continue = true;
            no-overwrites = true;
            embed-metadata = true;
            embed-chapters = true;
            embed-thumbnail = true;
            output = ''"%(title)s [%(id)s].%(ext)s"'';
            extractor-args = "youtubepot-bgutilscript:server_home=${bgutilPlugin}/share/bgutil-ytdlp-pot-provider";
          };
        };

        home.shellAliases.yt = "yt-dlp";
      };
  };
}
