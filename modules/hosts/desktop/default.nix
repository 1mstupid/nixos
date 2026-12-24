{
  self,
  inputs,
  ...
}: {
  flake.nixosConfigurations.nixos-btw = inputs.nixpkgs.lib.nixosSystem {
    modules = with self.nixosModules; [
      # gtk-overlay # Uncomment if you need GTK3/GTK4 live CSS reload (forces full GTK rebuilds)
      desktop
      desktopConfig
      amdDrivers
      sddm-autologin
      coding
      media
      studies
      apps
    ];
  };
}
