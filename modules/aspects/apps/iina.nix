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
        "m4v"
        "mov"
        "qt"
        "mkv"
        "webm"
        "avi"
        "wmv"
        "flv"
        "f4v"
        "mpg"
        "mpeg"
        "ts"
        "mts"
        "m2ts"
        "vob"
        "ogv"
        "ogm"
        "3gp"
        "3g2"
        "asf"
        "rm"
        "rmvb"
        # Audio
        "mp3"
        "m4a"
        "m4b"
        "aac"
        "flac"
        "wav"
        "aif"
        "aiff"
        "caf"
        "ogg"
        "oga"
        "opus"
        "wma"
        "mka"
        "ape"
        "wv"
        "ac3"
        "ra"
      ];
    };
  };
}
