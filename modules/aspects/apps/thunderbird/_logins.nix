{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.programs.thunderbird;

  loginModule =
    { config, ... }:
    {
      options = {
        origin = mkOption {
          type = types.str;
          example = "imap://mail.example.com";
          description = ''
            Server that the password is for, with no port or path for IMAP
            (`imap://<host>`) and SMTP (`smtp://<host>`, even over TLS). For
            CalDAV and CardDAV, it's `https://<host>`, and one login covers
            both.
          '';
        };

        realm = mkOption {
          type = types.str;
          default = config.origin;
          defaultText = lib.literalExpression "origin";
          description = ''
            For CalDAV, the realm that the server asks for a password with, as
            in its `WWW-Authenticate` header. IMAP and SMTP need the default.
          '';
        };

        username = mkOption {
          type = types.str;
          description = "Username, exactly as it's written in the account.";
        };

        passwordFile = mkOption {
          type = types.str;
          example = lib.literalExpression "config.age.secrets.mail-password.path";
          description = ''
            File with only the password in it. Environment variables written as
            `''${NAME}` are expanded when Thunderbird starts.
          '';
        };
      };
    };
in
{
  options.programs.thunderbird.logins = mkOption {
    type = types.listOf (types.submodule loginModule);
    default = [ ];
    description = ''
      Logins to copy into Thunderbird's password manager each time it starts.
    '';
  };

  config.programs.thunderbird.package = lib.mkIf (cfg.logins != [ ]) (
    pkgs.thunderbird.override {
      # NOTE: Not `extraPrefs`, which the wrapper puts through the shell
      extraPrefsFiles = [
        (pkgs.writeText "thunderbird-logins.js" ''
          {
            const logins = ${builtins.toJSON cfg.logins};
            ${builtins.readFile ./logins.js}
          }
        '')
      ];
      # Lets the script above use more than the functions for setting
      # preferences
      extraAutoConfig = ''pref("general.config.sandbox_enabled", false);'';
    }
  );
}
