# nixpkgs' age-plugin-fido2prf, with two patches:
#
# 1. fixes.patch:
#
#   - A shadowed `err` made the plugin ignore its successful PIN retry and fail
#     with "pin required", so keys with a PIN never worked
#     (https://github.com/FiloSottile/typage/issues/68)
#   - Builds against age 1.3.2, whose plugin library reports errors to age
#     instead of losing them and hanging
#
# 2. prompts.patch: Tells the user what the plugin is waiting for.
#
#   - If no security key is connected, it asks for one and waits for up to two
#     minutes instead of failing straight away
#   - It asks for a touch when the key starts flashing
{ age-plugin-fido2prf, lib }:
age-plugin-fido2prf.overrideAttrs (old: {
  pname = "age-plugin-fido2prf-patched";
  # `nix flake check` doesn't build this, so say so there when the patches need
  # another look, before they fail to apply
  patches =
    lib.throwIf (lib.versionAtLeast old.version "0.4.0")
      ''
        nixpkgs' age-plugin-fido2prf is now ${old.version}, which includes everything in
        fixes.patch. Drop that patch and vendorHash, update prompts.patch to
        apply without it, and then remove this check.
      ''
      (
        (old.patches or [ ])
        ++ [
          ./fixes.patch
          ./prompts.patch
        ]
      );
  vendorHash = "sha256-70VzJed8ssqCfidwJcxMCrKNe6F7lzjVS+zN13NEHqc=";
})
