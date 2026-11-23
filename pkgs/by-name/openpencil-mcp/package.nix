{
  buildNpmPackage,
  fetchurl,
  lib,
  nix-update-script,
}:
buildNpmPackage (finalAttrs: {
  pname = "openpencil-mcp";
  version = "0.17.0";

  # The npm tarball ships prebuilt `dist/`, so there's nothing to build; it
  # just doesn't ship a lockfile, so one is vendored alongside this file
  src = fetchurl {
    url = "https://registry.npmjs.org/@open-pencil/mcp/-/mcp-${finalAttrs.version}.tgz";
    hash = "sha256-TJjKOdSP5S/3ISpP7B1KtkCjx7FGOmis0CDfaXiV07o=";
  };

  postPatch = ''
    cp ${./package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-OrG6TSChUDRyx9cx+2T++rpUg2Vt7Xt/htVjjqg+PLs=";

  dontNpmBuild = true;

  # Regenerates package-lock.json against the new tarball. Keep this in step
  # with openpencil-bin: the app refuses an MCP server of another version.
  passthru.updateScript = nix-update-script { extraArgs = [ "--generate-lockfile" ]; };

  meta = {
    description = "MCP server for driving the OpenPencil design editor";
    homepage = "https://openpencil.dev/developers/mcp-server";
    changelog = "https://github.com/open-pencil/open-pencil/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    mainProgram = "openpencil-mcp";
    platforms = lib.platforms.all;
  };
})
