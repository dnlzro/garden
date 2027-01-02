# Daniel's choices that only apply on Rose Linux (see docs/roles.md)
{ den, ... }:
{
  den.aspects.rose-linux.daniel = {
    includes = with den.aspects; [
      apps.mpv
      apps.thunderbird
    ];

    # For the mail account in Pleasance's part of apps.thunderbird
    homeManager = { user, ... }: {
      age.secrets.mail-password.rekeyFile = user.secrets.file "mail-password";
    };
  };
}
