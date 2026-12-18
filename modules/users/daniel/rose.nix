# Daniel's choices that only apply on Rose. A host aspect's key named after a
# user is added to that user's own aspect on that host (see
# docs/roles.md).
{ den, ... }:
{
  den.aspects.rose.daniel = {
    includes = with den.aspects; [
      (macos.file-handlers [
        apps.gram
        apps.browsers.zen
        apps.iina
      ])
      (macos.dock-apps [
        apps.browsers.zen
        apps.gram
      ])
      apps.aerospace
      apps.ai.parakeet-mlx
      apps.ai.t3code
      apps.browsers.ardia
      apps.iina
      apps.mole
      apps.sonora
      apps.vicinae
    ];
  };
}
