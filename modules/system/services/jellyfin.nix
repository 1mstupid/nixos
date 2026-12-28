{...}: {
  flake.nixosModules.jellyfin = {...}: {
    users.groups.media = {};

    users.users.jellyfin.extraGroups = ["media"];

    systemd.tmpfiles.rules = [
      "d /srv/media        2775 root media -"
      "d /srv/media/movies 2775 root media -"
      "d /srv/media/shows  2775 root media -"
      "d /srv/media/music  2775 root media -"
    ];

    services.jellyfin = {
      enable = true;
    };

    networking.firewall.allowedTCPPorts = [
      8096
    ];
  };
}
