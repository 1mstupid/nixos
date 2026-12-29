{self, ...}: {
  flake.nixosModules.services = {
    imports = with self.nixosModules; [
      kmonad
      syncthing
      # komga
      # jellyfin
      miniflux
      changedetection
      rqbit
      tailscale
      # protonvpn
    ];
  };
}
