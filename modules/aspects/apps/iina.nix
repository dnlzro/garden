{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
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
