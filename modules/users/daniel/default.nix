{ den, ... }: {
  den.aspects.daniel = {
    includes = [
      den.batteries.define-user
      den.batteries.host-aspects
    ];

    identity = {
      name = "Daniel Lazaro";
      email = "git@dlazaro.ca";
    };
  };
}
