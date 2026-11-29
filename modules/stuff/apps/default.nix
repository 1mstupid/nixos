{
  self,
  inputs,
  moduleWithSystem,
  ...
}: {
  flake.nixosModules.apps = moduleWithSystem (
    {inputs', ...}: {pkgs, ...}: {
      imports = with self.nixosModules; [
        hyprland
        steam
        helium
      ];

      programs.appimage.enable = true;
      programs.appimage.binfmt = true;

      environment.systemPackages = with pkgs; [
        nchat
        libqalculate
        (callPackage ../../../packages/localsend-cli.nix {})
      ];
    }
  );
}
