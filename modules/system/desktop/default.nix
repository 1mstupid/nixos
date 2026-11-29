{
  self,
  moduleWithSystem,
  ...
}: {
  flake.nixosModules.desktop = moduleWithSystem (
    {pkgs, ...}: let
      modules = with self.nixosModules; [
        services
        sessions
        core
        nix-ld
        theme
        audio
        network
      ];
    in {
      imports = modules;

      programs.dconf.enable = true;

      services.dbus.enable = true;

      environment.pathsToLink = ["/share"];

      environment.systemPackages = with pkgs; [
        awww
        cava
        wf-recorder
        gsettings-desktop-schemas
        glib
        swayidle
        xdg-desktop-portal
        zenity
        grim
        satty
        imagemagick
        slurp
        wl-clipboard
        cliphist
        wlsunset
      ];
    }
  );
}
