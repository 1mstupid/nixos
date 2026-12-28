{...}: {
  flake.nixosModules.protonvpn = {
    config,
    pkgs,
    ...
  }: {
    environment.systemPackages = with pkgs; [
      wireguard-tools
    ];

    sops.secrets."proton_wg_conf" = {
      format = "binary";
      sopsFile = ../../system/secrets/proton-wg.conf;
      owner = "root";
      group = "root";
      mode = "0400";
    };

    networking.wg-quick.interfaces."wg-proton" = {
      configFile = config.sops.secrets."proton_wg_conf".path;
      autostart = true;
    };
  };
}
