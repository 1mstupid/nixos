{self, ...}: {
  flake.nixosModules.services = {
    imports = with self.nixosModules; [
      kmonad
      syncthing
      # komga
      # jellyfin
      miniflux
      rqbit
      tailscale
      # protonvpn
    ];
  };
}
