# Corten-Matrix

## Setting up with Beeper

1. Turn on `services.corten-matrix.beeper.enable` for the host and deploy. The service will wait for a Beeper login before it attempts to start.

2. Log in to Beeper and restart. The service then registers the bridge as `sh-imessage`, and saves the config that Beeper returns in `beeper-config.yaml`.

   ```sh
   corten-matrix bbctl login
   systemctl restart corten-matrix
   ```

3. Turn off Contact Key Verification on the Apple ID.

4. Stop the bridge, log in to iMessage, and start it again.

   ```sh
   systemctl stop corten-matrix
   corten-matrix login
   systemctl start corten-matrix
   ```

   Choose "Apple ID (External Key)" and paste the hardware key extracted from the Mac. The bridge registers under the handles that the Apple ID has at that moment. To bridge texts, your phone number needs to be one of them (see step 5).

   The bridge then creates its own management room and posts a welcome message there.

5. To bridge texts (SMS and RCS) as well, go to Settings > Apps > Messages > Text Message Forwarding on the iPhone and turn on `Mac-<serial>`.

Run only one `sh-imessage` bridge at a time. If another one starts, on another host or through `bbctl` somewhere else, Beeper disconnects this one and may reject its token.

## Setting up with your own homeserver

Set `settings.homeserver.address`, `settings.homeserver.domain`, and `settings.bridge.permissions`. With Synapse on the same host, the service registers the bridge with Synapse. Then do steps 3 to 5 above.

## Contacts from a CardDAV server

By default, the bridge gets contact names from iCloud. To use another CardDAV server, set `carddav.file` to the path of a YAML file, such as an agenix secret. The file looks like this:

```yaml
email: mail@example.com
password: "the app password"
# Only needed when the bridge can't find them from the email
url: https://dav.example.com/
username: someone
```

Be sure to quote the password so that YAML doesn't misinterpret special characters in it. This repo keeps the file in `carddav.age`, which every host shares. Each time the service starts, it encrypts the password with the bridge's key in `carddav.key`.

## Fixing problems

**The log says "The as_token was not accepted".** Beeper has issued a new registration for `sh-imessage`. To fetch it again and keep the iMessage login, run:

```sh
rm /var/lib/corten-matrix/beeper-config.yaml
systemctl restart corten-matrix
```

**iMessage works, but texts from the iPhone don't reach the bridge.** The iPhone only forwards texts to devices that use your phone number, so the bridge needs it as a handle. To see the handles the bridge uses, run:

```sh
journalctl -u corten-matrix -o cat -g 'our handles' -n 1
```

If no `tel:` handle is listed, go to Settings > Apps > Messages > Send & Receive on the iPhone and tick your phone number. Then log in again (step 4), and turn forwarding to the bridge off and back on.

**The management room shows your name or a broken picture.** Beeper hides the bridge bot from the member list, so it names the room after you. These commands set the room's name and picture, acting as the bot:

```sh
nix shell nixpkgs#yq-go nixpkgs#curl nixpkgs#sqlite

cfg=/run/corten-matrix/config.yaml
hs=$(yq .homeserver.address $cfg)
token=$(yq .appservice.as_token $cfg)
bot="%40$(yq .appservice.bot.username $cfg)%3A$(yq .homeserver.domain $cfg)"
room=$(runuser -u corten-matrix -- sqlite3 -readonly /var/lib/corten-matrix/corten-matrix.db 'SELECT management_room FROM "user"' | sed 's/^!/%21/')

put() {
  curl -sS -X PUT -H "Authorization: Bearer $token" -H 'Content-Type: application/json' \
    "$hs/_matrix/client/v3/rooms/$room/state/$1?user_id=$bot" -d "$2"
  echo
}
put m.room.name '{"name":"iMessage bridge bot"}'
put m.room.avatar '{"url":"mxc://maunium.net/tManJEpANASZvDVzvRvhILdX"}'
```
