{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.style = {
    pkgs,
    lib,
    ...
  }: let
  in {
    imports = [
      inputs.stylix.nixosModules.stylix
    ];
    nixpkgs.overlays = [
      inputs.apple-fonts.overlays.default
    ];
    fonts.packages = [
      pkgs.nerd-fonts.fira-mono
      pkgs.nerd-fonts.gohufont
      pkgs.maple-mono.NL-NF
      pkgs.udev-gothic-nf
      pkgs.sf-pro-nerd
    ];
    environment.systemPackages = with pkgs; [
      nautilus
      papirus-icon-theme
      gnome-themes-extra
      bibata-cursors
    ];

    environment.variables = {
      xcursor_theme = "bibata-modern-classic";
      xcursor_size = "24";
    };

    stylix = {
      icons = {
        enable = true;
        package = pkgs.papirus-icon-theme;
        dark = "papirus-dark";
        light = "papirus-light";
      };

      targets = {
        gtk.enable = true;
      };

      fonts = {
        serif = {
          package = pkgs.sf-pro-nerd;
          name = "sfprodisplay nerd font";
        };

        monospace = {
          package = pkgs.nerd-fonts.fira-mono;
          name = "firamono nerd font";
        };

        sizes.desktop = 11;
      };

      cursor = {
        name = "bibata-modern-classic";
        package = pkgs.bibata-cursors;
        size = 24;
      };
    };
  };
}
