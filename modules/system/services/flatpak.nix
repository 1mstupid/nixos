{...}: {
  flake.nixosModules.flatpak = {
    config,
    lib,
    pkgs,
    ...
  }: {
    services.flatpak = {
      enable = true;

      remotes = [
        {
          name = "flathub";
          location = "https://dl.flathub.org/repo/flathub.flatpakrepo";
        }
      ];

      package = [
        {
          flatpakref = "https://flatpak.ladybird.org/ladybird.flatpakref";
          sha256 = "11yvglmzxaxzhlkiy2qvybvas2djl8rzzcad1j86dksb528csr3q";
        }
      ];
    };
  };
}
