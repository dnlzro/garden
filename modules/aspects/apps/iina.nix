{
  den.aspects.apps.iina = {
    description = ''
      IINA, a video and audio player for macOS. It can open video and audio
      files (see `macos.file-handlers`).
    '';

    homeManager = { pkgs, ... }: { home.packages = [ pkgs.iina ]; };

    file-types = { pkgs, ... }: {
      app = "${pkgs.iina}/Applications/IINA.app";
      utis = [
        "public.movie"
        "public.audiovisual-content"
        "public.audio"
      ];
      extensions = [
        "mp4"
        "mov"
        "mkv"
        "webm"
        "avi"
        "wmv"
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
