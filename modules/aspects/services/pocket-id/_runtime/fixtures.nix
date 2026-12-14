{
  group = {
    admins.friendly_name = "Admins";
    family.friendly_name = "Family";
  };

  # A confidential client limited to one group, with its secret from a file
  client.web-app = {
    name = "Web App";
    callback_urls = [ "https://web-app.example.com/auth/callback" ];
    allowed_user_groups = [ "family" ];
    client_secretFile = "/etc/pocket-id-web-app-secret";
  };

  # A public client, open to everyone
  client.phone-app = {
    name = "Phone App";
    callback_urls = [ "phoneapp://callback" ];
    is_public = true;
  };

  user.alice = {
    email = "alice@example.com";
    first_name = "Alice";
    groups = [
      "admins"
      "family"
    ];
  };
}
