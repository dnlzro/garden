{
  den.aspects.macos.hushlogin = {
    description = ''
      Hides the "Last login" message when you open a terminal on a Mac.
    '';

    homeDarwin = {
      home.file.".hushlogin".text = "";
    };
  };
}
