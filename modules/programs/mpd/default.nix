{self, ...}: {
  flake.nixosModules.mpd = {pkgs, ...}: let
    mpcAdd = import ../../../packages/mpc-add.nix {inherit pkgs;};
    ytmusic = import ../../../packages/ytmusic-sync.nix {inherit pkgs;};
    mpcDesktopItem = pkgs.makeDesktopItem {
      name = "mpc";
      desktopName = "Add to MPD";
      genericName = "Add music to MPD playlist";
      comment = "Add audio files and playlists to MPD";
      exec = "${mpcAdd}/bin/mpc-add %F";
      icon = "audio-x-generic";
      terminal = false;
      categories = ["AudioVideo" "Audio"];
      mimeTypes = [
        "audio/mpeg"
        "audio/flac"
        "audio/ogg"
        "audio/wav"
        "audio/aac"
        "audio/mp4"
        "audio/x-wav"
        "audio/x-flac"
        "audio/x-vorbis+ogg"
        "audio/x-mpegurl"
        "audio/mpegurl"
        "application/vnd.apple.mpegurl"
        "application/x-mpegurl"
      ];
      type = "Application";
    };

    config = pkgs.writeText "mpd.conf" ''
      music_directory    "/home/waltz/Music"
      playlist_directory "/home/waltz/.local/share/mpd/playlists"
      db_file            "/home/waltz/.local/share/mpd/database"
      state_file         "/home/waltz/.local/share/mpd/state"
      sticker_file       "/home/waltz/.local/share/mpd/sticker.sql"

      bind_to_address "127.0.0.1"
      port "6600"

      audio_output {
        type "pipewire"
        name "PipeWire"
      }
    '';

    mpdUserService = pkgs.writeShellApplication {
      name = "mpd-user";

      runtimeInputs = [pkgs.mpd];

      text = ''
        mkdir -p "$HOME/.local/share/mpd/playlists"

        exec ${pkgs.mpd}/bin/mpd \
          --no-daemon \
          "${config}"
      '';
    };
  in {
    environment.systemPackages = [
      pkgs.rmpc
      pkgs.mpd
      pkgs.mpc
      mpcAdd
      mpcDesktopItem
      mpdUserService
      ytmusic.ytmusicSync
      ytmusic.organizeMusic
      ytmusic.importPlaylists
    ];

    systemd.user.services.mpd = {
      enable = true;
      description = "Music Player Daemon";
      wantedBy = ["default.target"];
      after = [
        "pipewire.service"
        "wireplumber.service"
      ];

      serviceConfig = {
        ExecStart = "${mpdUserService}/bin/mpd-user";
        Restart = "on-failure";
        RestartSec = 2;
      };
    };

    systemd.user.services.ytmusic-sync = {
      description = "Sync YouTube Music playlists and organize library";
      after = ["network-online.target"];
      wants = ["network-online.target"];

      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${ytmusic.ytmusicSync}/bin/ytmusic-sync";
      };
    };

    systemd.user.timers.ytmusic-sync = {
      description = "Daily YouTube Music sync";
      wantedBy = ["timers.target"];

      timerConfig = {
        OnCalendar = "daily";
        Persistent = true;
        RandomizedDelaySec = "15m";
      };
    };
  };
}
