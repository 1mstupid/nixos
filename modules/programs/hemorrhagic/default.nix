{
  moduleWithSystem,
  ...
}: {
  flake.nixosModules.hemorrhagic = moduleWithSystem (
    {inputs', ...}: {
      environment.systemPackages = [
        inputs'.hemorrhagic.packages.default
      ];
    }
  );
}
