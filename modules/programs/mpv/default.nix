{
  inputs,
  moduleWithSystem,
  ...
}: {
  flake.nixosModules.mpv = moduleWithSystem (
    {self'}: {
      environment.systemPackages = with self'.packages; [
        mpv
      ];

      # Ensure XDG routes mpv URLs and .torrent files to mpv
      xdg.mime.defaultApplications = {
        "x-scheme-handler/mpv" = "mpv-url-handler.desktop";
        "application/x-bittorrent" = "mpv.desktop";
      };
    }
  );

  perSystem = {pkgs, ...}: let
    mpvConfig = inputs.mpv;

    # Stream .torrent files and magnet links directly in mpv via companion Go binary.
    # Installed as an mpv script directory so main.lua locates the companion next to itself.
    mpvGotorrent = pkgs.stdenvNoCC.mkDerivation rec {
      pname = "mpv-gotorrent";
      version = "1.1.1";

      src = pkgs.fetchurl {
        url = "https://github.com/BioHazard786/mpv-gotorrent/releases/download/v${version}/mpv-gotorrent_v${version}_linux_amd64.tar.gz";
        hash = "sha256-cFVW20zEgouCec7i3FbsZc1r/a+0J5GcNZpWHuUjivE=";
      };

      sourceRoot = ".";

      installPhase = ''
        runHook preInstall
        install -Dm644 main.lua $out/share/mpv/scripts/mpv-gotorrent/main.lua
        install -Dm755 mpv-gotorrent $out/share/mpv/scripts/mpv-gotorrent/mpv-gotorrent
        runHook postInstall
      '';

      passthru.scriptName = "mpv-gotorrent";
    };

    mpvWithScripts = pkgs.mpv.override {
      scripts = [
        pkgs.mpvScripts.mpris
        mpvGotorrent
      ];
    };

    mpvPackage = pkgs.symlinkJoin {
      name = "mpv";
      paths = [mpvWithScripts];
      nativeBuildInputs = [pkgs.makeWrapper];
      postBuild = ''
        wrapProgram $out/bin/mpv \
          --add-flags "--config-dir=${mpvConfig}" \
          --prefix PATH : ${
          pkgs.lib.makeBinPath [
            pkgs.yt-dlp
            pkgs.ffmpeg
            pkgs.curl
          ]
        }

        # Copy the desktop file without preserving read-only permissions
        rm -f $out/share/applications/mpv.desktop
        cp --no-preserve=mode ${mpvWithScripts}/share/applications/mpv.desktop $out/share/applications/mpv.desktop

        # Replace the basic command with our wrapped $out/bin/mpv path and advertise .torrent support
        substituteInPlace $out/share/applications/mpv.desktop \
          --replace-fail "Exec=mpv" "Exec=$out/bin/mpv" \
          --replace-fail "MimeType=" "MimeType=application/x-bittorrent;"
      '';
    };
  in {
    packages = {
      mpv = mpvPackage;
    };
  };
}
