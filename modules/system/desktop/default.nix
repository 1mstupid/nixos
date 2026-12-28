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

      services.gnome.gnome-keyring.enable = true;
      security.pam.services.lightdm.enableGnomeKeyring = true;
      security.pam.services.login.enableGnomeKeyring = true;

      services.dbus.enable = true;

      environment.pathsToLink = ["/share"];

      environment.systemPackages = with pkgs; [
        awww
        cava
        gpu-screen-recorder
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
        ddcutil
        gvfs
        imv
        libnotify
      ];
    }
  );
}
