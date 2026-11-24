{
  inputs,
  moduleWithSystem,
  ...
}: {
  flake.nixosModules.mpv = moduleWithSystem (
    {self'}: {
      environment.systemPackages = with self'.packages; [
        mpv
        mpv-single
        mpv-desktop
        mpv-url-handler
        mpv-url-handler-desktop
      ];

      # Ensure XDG routes the mpv scheme to your handler desktop file
      xdg.mime.defaultApplications = {
        "x-scheme-handler/mpv" = "mpv-url-handler.desktop";
      };
    }
  );

  perSystem = {pkgs, ...}: let
    mpvConfig = inputs.mpv;

    mpvWithScripts = pkgs.mpv.override {
      scripts = [pkgs.mpvScripts.mpris];
    };

    mpvPackage = pkgs.symlinkJoin {
      name = "mpv";
      paths = [mpvWithScripts];
      nativeBuildInputs = [pkgs.makeWrapper];
      postBuild = ''
        # Remove upstream desktop entry so our custom one wins
        rm -f $out/share/applications/mpv.desktop

        wrapProgram $out/bin/mpv \
          --add-flags "--config-dir=${mpvConfig}" \
          --prefix PATH : ${
          pkgs.lib.makeBinPath [
            pkgs.yt-dlp
            pkgs.ffmpeg
          ]
        }
      '';
    };

    # Single-instance wrapper with IPC support
    mpvSingle = pkgs.writeShellApplication {
      name = "mpv-single";

      runtimeInputs = [
        pkgs.jq
        pkgs.socat
        pkgs.coreutils
      ];

      text = ''
        SOCKET="''${XDG_RUNTIME_DIR:-/tmp}/mpv-socket"

        send_to_mpv() {
            local file

            for file in "$@"; do
                jq -nc --arg file "$file" \
                    '{"command":["loadfile",$file,"append"]}' |
                    socat - "UNIX-CONNECT:$SOCKET" || return 1
            done
        }

        if [ -S "$SOCKET" ]; then
            if send_to_mpv "$@"; then
                exit 0
            fi

            # Stale or dead socket
            rm -f "$SOCKET"
        fi

        exec ${mpvPackage}/bin/mpv \
            --input-ipc-server="$SOCKET" \
            --idle=yes \
            "$@"
      '';
    };
    # Desktop entry uses our single-instance wrapper
    mpvDesktop = pkgs.makeDesktopItem {
      name = "mpv";
      desktopName = "mpv";
      genericName = "Media Player";
      comment = "Play videos and audio files";
      exec = "${mpvSingle}/bin/mpv-single %F";
      icon = "mpv";
      terminal = false;
      categories = [
        "AudioVideo"
        "Player"
      ];
      mimeTypes = [
        "video/*"
        "audio/*"
      ];
    };

    # URL handler
    mpvUrlHandler = pkgs.writeShellScriptBin "mpv-url-handler" ''
      URL="$1"

      # Strip mpv:// prefix and URL-decode
      ENCODED=$(echo "$URL" | sed 's#mpv://##')

      CLEAN=$(${pkgs.python3}/bin/python3 -c \
        "import urllib.parse, sys; print(urllib.parse.unquote(sys.argv[1]))" \
        "$ENCODED")

      exec ${mpvSingle}/bin/mpv-single "$CLEAN"
    '';

    # URL handler desktop entry
    mpvUrlHandlerDesktop = pkgs.makeDesktopItem {
      name = "mpv-url-handler";
      desktopName = "MPV URL Handler";
      exec = "${mpvUrlHandler}/bin/mpv-url-handler %u";
      terminal = false;
      noDisplay = true;
      mimeTypes = ["x-scheme-handler/mpv"];
    };
  in {
    packages = {
      mpv = mpvPackage;
      mpv-single = mpvSingle;
      mpv-desktop = mpvDesktop;
      mpv-url-handler = mpvUrlHandler;
      mpv-url-handler-desktop = mpvUrlHandlerDesktop;
    };
  };
}
