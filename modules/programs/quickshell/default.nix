{
  moduleWithSystem,
  inputs,
  ...
}:
{
  flake.nixosModules.quickshell = moduleWithSystem (
    {
      self',
      pkgs,
      ...
    }:
    { config, ... }: {
      environment.systemPackages =
        (with self'.packages; [quickshell])
        ++ [pkgs.kdePackages.qtmultimedia];
    }
  );
  perSystem = { pkgs, ... }: {
    packages.quickshell = inputs.wrappers.wrappers.quickshell.wrap {
      inherit pkgs;
      configDir = inputs.quickshell;
      configFile = "${inputs.quickshell}/shell.qml";
    };
  };
}
