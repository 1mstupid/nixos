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
        firefox
      ];

      programs.appimage.enable = true;
      programs.appimage.binfmt = true;

      nixpkgs.overlays = [
        (self: super: {
          libsecret = super.libsecret.overrideAttrs (oldAttrs: {
            doCheck = false;
          });
        })
      ];
      environment.systemPackages = with pkgs; [
        nchat
        inputs'.quickshell.packages.default
        ayugram-desktop
        libqalculate
        (callPackage ../../../packages/localsend-cli.nix {})
      ];
    }
  );
}
