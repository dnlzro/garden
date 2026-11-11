{ den, ... }: {
  den.hosts.aarch64-darwin.rose = {
    users.daniel.classes = [ "homeManager" ];
  };

  den.aspects.rose.includes = with den.aspects; [
    roles.default
  ];
}
