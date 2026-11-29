{self, ...}: {
  flake.nixosModules.mpd = {pkgs, ...}: let
    mpcAdd = pkgs.writeShellScriptBin "mpc-add" ''
      set -euo pipefail

      music_dir="$HOME/Music"
      mpc="${pkgs.mpc}/bin/mpc"

      # MPD connection settings
      host="127.0.0.1"
      port="6600"

      # Read the current playback state before modifying the queue.
      status="$("$mpc" status || true)"

      if printf '%s\n' "$status" | grep -q '\[playing\]\|\[paused\]'; then
        was_active=1
      else
        was_active=0
      fi

      # Send an MPD command and return its response.
      mpd_command() {
        local command="$1"
        {
          printf '%s\n' "$command"
          printf 'close\n'
        } | ${pkgs.netcat}/bin/nc "$host" "$port"
      }

      first_id=""

      for file in "$@"; do
        file="$(realpath "$file")"

        case "$file" in
          "$music_dir"/*)
            relative="''${file#"$music_dir"/}"

            if [ "$was_active" -eq 1 ]; then
              "$mpc" add "$relative"
            else
              response="$(mpd_command "addid \"$relative\"")"

              id="$(printf '%s\n' "$response" |
                sed -n 's/^Id: //p' |
                head -n1)"

              if [ -n "$id" ] && [ -z "$first_id" ]; then
                first_id="$id"
              fi
            fi
            ;;
          *)
            echo "File is outside MPD music directory: $file" >&2
            ;;
        esac
      done

      # Start exactly at the first newly added song if previously stopped.
      if [ "$was_active" -eq 0 ] && [ -n "$first_id" ]; then
        mpd_command "playid $first_id" >/dev/null
      fi
    '';

    mpcDesktopItem = pkgs.makeDesktopItem {
      name = "mpc";
      desktopName = "Add to MPD";
      genericName = "Add music to MPD playlist";
      comment = "Add audio files to the MPD playlist";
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
        mkdir -p \
          "$HOME/.local/share/mpd/playlists"

        exec ${pkgs.mpd}/bin/mpd \
          --no-daemon \
          "${config}"
      '';
    };
  in {
    environment.systemPackages = [
      pkgs.mpd
      pkgs.mpc
      mpcDesktopItem
      mpcAdd
      mpdUserService
    ];

    systemd.services.mpd.enable = false;

    systemd.user.services.mpd = {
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
  };
}
