{...}: {
  flake.nixosModules.changedetection = {...}: {
    services.changedetection-io = {
      enable = true;
      listenAddress = "127.0.0.1";
      port = 5000;
      baseURL = "http://127.0.0.1:5000";
    };

    systemd.services.changedetection-io = {
      after = ["podman-sockpuppetbrowser.service"];
      wants = ["podman-sockpuppetbrowser.service"];
      serviceConfig.Environment = [
        "PLAYWRIGHT_DRIVER_URL=ws://127.0.0.1:3000"
      ];
    };

    virtualisation.podman.enable = true;
    virtualisation.oci-containers = {
      backend = "podman";
      containers = {
        byparr = {
          image = "ghcr.io/thephaseless/byparr:latest";

          ports = [
            "127.0.0.1:8191:8191"
          ];

          extraOptions = [
            "--shm-size=1g"
          ];
        };
        sockpuppetbrowser = {
          image = "docker.io/dgtlmoon/sockpuppetbrowser:latest";
          ports = [
            "127.0.0.1:3000:3000"
          ];
          environment = {
            SCREEN_WIDTH = "1920";
            SCREEN_HEIGHT = "1080";
            SCREEN_DEPTH = "16";
            MAX_CONCURRENT_CHROME_PROCESSES = "2";
          };
          extraOptions = [
            "--cap-add=SYS_ADMIN"
            "--shm-size=1g"
            "--dns=1.1.1.1"
            "--dns=9.9.9.9"
            "--dns-search=."
          ];
        };
      };
    };

    networking.firewall.interfaces."podman0" = {
      allowedUDPPorts = [53];
      allowedTCPPorts = [53];
    };
  };
}
