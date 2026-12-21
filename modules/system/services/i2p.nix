{...}: {
  flake.nixosModules.i2pd = {...}: {
    containers.i2pd-container = {
      autoStart = true;

      config = {...}: {
        system.stateVersion = "23.05";
        networking.firewall.allowedTCPPorts = [
          7656
          7070
          4447
          4444
        ];

        services.i2pd = {
          enable = true;

          settings = {
            # Web console (access directly, NOT through port 4444)
            http = {
              enabled = true;
              # address = "0.0.0.0"; # Uncomment ONLY if privateNetwork = true
              port = 7070;
            };

            # HTTP proxy for .i2p sites
            httpproxy = {
              enabled = true;
              # address = "0.0.0.0"; # Uncomment ONLY if privateNetwork = true
              port = 4444;
            };

            # SOCKS5 proxy
            socksproxy = {
              enabled = true;
              port = 4447;
            };

            sam.enabled = false;
          };
        };
      };
    };
  };
}
