{ den, ... }: {
  den.hosts.aarch64-darwin.rose = { };

  den.aspects.rose.includes = with den.aspects; [
    roles.default
  ];
}
