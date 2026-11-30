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
        wrapProgram $out/bin/mpv \
          --add-flags "--config-dir=${mpvConfig}" \
          --prefix PATH : ${
          pkgs.lib.makeBinPath [
            pkgs.yt-dlp
            pkgs.ffmpeg
          ]
        }

        # Copy the desktop file without preserving read-only permissions
        rm -f $out/share/applications/mpv.desktop
        cp --no-preserve=mode ${mpvWithScripts}/share/applications/mpv.desktop $out/share/applications/mpv.desktop
            
        # Replace the basic command with our wrapped $out/bin/mpv path
        substituteInPlace $out/share/applications/mpv.desktop \
          --replace-fail "Exec=mpv" "Exec=$out/bin/mpv"
      '';
    };
  in {
    packages = {
      mpv = mpvPackage;
    };
  };
}
