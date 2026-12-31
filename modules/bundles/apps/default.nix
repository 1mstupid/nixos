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
        hemorrhagic
        steam
        helium-browser
        keepassxc
      ];

      programs.appimage.enable = true;
      programs.appimage.binfmt = true;

      environment.systemPackages = with pkgs; [
        nchat
        inputs'.quickshell.packages.default
        libqalculate
      ];
    }
  );
}
