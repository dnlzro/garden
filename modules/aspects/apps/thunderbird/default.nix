{
  den.aspects.apps.thunderbird = {
    description = ''
      Thunderbird, for mail, calendars, and contacts, on Linux. Chat is turned
      off, and tasks are hidden.

      Accounts are Home Manager's own (`accounts.email.accounts`, and likewise
      for `calendar` and `contact`), with `thunderbird.enable = true` on each.

      Home Manager can't give Thunderbird their passwords, so this aspect adds
      `programs.thunderbird.logins`. Each time Thunderbird starts, it copies
      each login's password from its file into its own password manager:

        homeManager = { config, ... }: {
          age.secrets.mail-password.rekeyFile = ./mail-password.age;
          programs.thunderbird.logins = [
            {
              origin = "imap://mail.example.com";
              username = "me@example.com";
              passwordFile = config.age.secrets.mail-password.path;
            }
          ];
        };

      A password that you change goes in its file, or the old one comes back at
      the next start. A login that you remove from the list stays in
      Thunderbird until you delete it there.
    '';

    homeManager =
      { config, ... }:
      {
        imports = [ ./_logins.nix ];

        programs.thunderbird = {
          enable = true;
          profiles.Default = {
            isDefault = true;
            settings = {
              "mail.chat.enabled" = false;
              "mail.inappnotifications.enabled" = false;
              "mail.shell.checkDefaultClient" = false;
              "mailnews.start_page.enabled" = false;
              "datareporting.healthreport.uploadEnabled" = false;
              # Don't add everyone you email to an address book
              "mail.collect_email_address_outgoing" = false;
              # Start replies above the quote, with the signature in between
              "mail.identity.default.reply_on_top" = 1;
              "mail.identity.default.sig_bottom" = false;
              # Load chrome/userChrome.css (symlinked below)
              "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
            };
          };
        };

        home.file.".thunderbird/Default/chrome/userChrome.css" = config.lib.file.mkSymlink ./userChrome.css;
      };
  };
}
