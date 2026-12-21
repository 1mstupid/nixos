{moduleWithSystem, ...}: {
  flake.nixosModules.network = moduleWithSystem (
    {
      config,
      pkgs,
      ...
    }: {
      networking.hostName = "waltz";

      networking.networkmanager = {
        enable = true;
        dns = "systemd-resolved";
      };

      networking.firewall = {
        enable = true;
        allowPing = false;
        checkReversePath = "loose";
        allowedTCPPorts = [22000];
        allowedUDPPorts = [22000 21027];
      };
      networking.nameservers = [
        "1.1.1.1"
        "9.9.9.9"
      ];

      services.resolved = {
        enable = true;
        settings.Resolve = {
          DNSSEC = "allow-downgrade";
          DNSOverTLS = "opportunistic";
          FallbackDNS = [
            "9.9.9.9#dns.quad9.net"
            "149.112.112.112#dns.quad9.net"
            "2620:fe::fe#dns.quad9.net"
            "2620:fe::9#dns.quad9.net"
          ];
        };
      };
      systemd.services.NetworkManager-wait-online.enable = false;

      networking.hostFiles = [
        ./hosts.txt
      ];
    }
  );
}
