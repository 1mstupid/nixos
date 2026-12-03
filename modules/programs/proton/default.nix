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
      defaultSopsFile = ./secrets/proton-wg.conf;
      age.sshKeyPaths = ["/etc/ssh/ssh_host_ed25519_key"];

      secrets."proton_wg_conf" = {
        format = "binary";
        sopsFile = ./secrets/proton-wg.conf;
        owner = "root";
        group = "root";
        mode = "0400";
      };
    };

    networking.firewall.checkReversePath = "loose";

    networking.wg-quick.interfaces."wg-proton" = {
      configFile = config.sops.secrets."proton_wg_conf".path;
      autostart = true;
    };
  };
}
