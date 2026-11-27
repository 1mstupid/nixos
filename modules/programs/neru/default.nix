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

      services.neru = {
        enable = true;
        package = self'.packages.neru;

        settings = {
          hotkeys = {
            "Primary+Shift+Space" = "hints --action left_click";
            "Primary+Shift+G" = "grid --action left_click";
          };
        };
      };
    }
  );

  perSystem = {pkgs, ...}: {
    # Define packages here if needed.
  };
}
