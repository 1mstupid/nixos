{...}: {
  flake.nixosModules.protonvpn = {
    config,
    pkgs,
    ...
  }: {
    environment.systemPackages = with pkgs; [
      wireguard-tools
      sops
      age
    ];

    sops = {
      defaultSopsFile = ../../system/secrets/proton-wg.conf; # or ./secrets/proton-wg.conf if inside modules/system/secrets/
      age.keyFile = "/home/waltz/.config/sops/age/keys.txt";

      secrets."proton_wg_conf" = {
        format = "binary";
        sopsFile = ../../system/secrets/proton-wg.conf;
        owner = "root";
        group = "root";
        mode = "0400";
      };
    };

    systemd.services."wg-quick-wg-proton" = {
      after = ["sops-install-secrets.service"];
      wants = ["sops-install-secrets.service"];
    };

    networking.firewall.checkReversePath = "loose";

    networking.wg-quick.interfaces."wg-proton" = {
      configFile = config.sops.secrets."proton_wg_conf".path;
      autostart = true;
    };
  };
}
