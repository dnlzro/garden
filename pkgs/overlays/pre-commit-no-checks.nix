# TODO: Delete once nixpkgs-unstable includes NixOS/nixpkgs#592136
#
# pre-commit's tests need a source-built dotnet-sdk, which needs Swift on
# darwin. Swift fails to build on Hydra at the current nixpkgs revision (a
# malformed patch), so none of that is cached. Skipping the tests drops dotnet
# and Swift from pre-commit's build entirely.
#
# DOTNET_ROOT and NuGetAudit are removed too, since DOTNET_ROOT references the
# SDK even when the tests don't run.
_final: prev: {
  pre-commit = prev.pre-commit.overridePythonAttrs (old: {
    doCheck = false;
    nativeCheckInputs = [ ];
    env = removeAttrs (old.env or { }) [
      "DOTNET_ROOT"
      "NuGetAudit"
    ];
  });
}
