{
  inputs,
  moduleWithSystem,
  ...
}: {
  flake.nixosModules.neru = moduleWithSystem (
    {self'}: {
      pkgs,
      lib,
      ...
    }: {
      nixpkgs.overlays = [
        inputs.neru.overlays.default
      ];

      imports = [
        inputs.neru.nixosModules.default
      ];

      services.gnome.at-spi2-core.enable = true;

      services.neru = {
        enable = true;
        package = pkgs.neru;

        configFile = ./config.toml;
      };
      systemd.user.services.neru = {
        after = ["kmonad.service"];
        requires = ["kmonad.service"];
      };
    }
  );

  perSystem = {pkgs, ...}: {
  };
}
