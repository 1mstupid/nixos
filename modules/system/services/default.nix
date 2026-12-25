{self, ...}: {
  flake.nixosModules.services = {
    imports = with self.nixosModules; [
      kmonad
      syncthing
      # komga
      jellyfin
      rqbit
      tailscale
      # protonvpn
    ];
  };
}
