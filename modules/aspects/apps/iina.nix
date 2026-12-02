{ aspectPath, lib, ... }:
let
  description = ''
    The IINA media player. It can be made the default for audio and video files
    (see macos.file-handlers).
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager = { pkgs, ... }: { home.packages = [ pkgs.iina ]; };

    file-types = { pkgs, ... }: {
      app = "${pkgs.iina}/Applications/IINA.app";
      utis = [
        "public.movie"
        "public.audiovisual-content"
        "public.audio"
      ];
      extensions = [
        # Video
        "mp4"
        "mov"
        "mkv"
        "webm"
        "avi"
        "wmv"
        # Audio
        "mp3"
        "m4a"
        "m4b"
        "aac"
        "flac"
        "wav"
        "ogg"
        "opus"
      ];
    };
  };
}
