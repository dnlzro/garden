# Reusable updater for the repo's custom packages (pkgs/by-name). Wraps
# nix-update, which fetches each package's source and rewrites version + source
# hash.
#
#   update-pkgs                  # update every flake package (best effort)
#   update-pkgs foo bar          # update only the named packages
#   update-pkgs foo -- --build   # also build to refresh vendor/cargo hashes
{
  git,
  jq,
  nix,
  nix-update,
  writeShellApplication,
}:
writeShellApplication {
  name = "update-pkgs";
  meta.description = "Update custom package sources via nix-update";
  runtimeInputs = [
    nix-update
    nix
    jq
    git
  ];
  text = builtins.readFile ./script.bash;
}
