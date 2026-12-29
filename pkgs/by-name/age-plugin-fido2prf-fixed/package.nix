# nixpkgs' age-plugin-fido2prf, with prompts.patch:
#
# Tells the user what the plugin is waiting for:
#   - If no security key is connected, it asks for one and waits for up to two
#     minutes instead of failing straight away
#   - It asks for a touch when the key starts flashing
{ age-plugin-fido2prf }:
age-plugin-fido2prf.overrideAttrs (old: {
  pname = "age-plugin-fido2prf-patched";
  patches = (old.patches or [ ]) ++ [ ./prompts.patch ];
})
