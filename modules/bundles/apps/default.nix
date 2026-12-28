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
        helium-browser
        keepassxc
      ];

      programs.appimage.enable = true;
      programs.appimage.binfmt = true;

      environment.systemPackages = with pkgs; [
        nchat
        inputs'.quickshell.packages.default
        ayugram-desktop
        libqalculate
      ];
    }
  );
}
