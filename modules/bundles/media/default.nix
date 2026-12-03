{
  self,
  moduleWithSystem,
  ...
}:
{
  flake.nixosModules.media = moduleWithSystem (
    { pkgs, ... }:
    let
      modules = with self.nixosModules; [
        mpd
        mpv
      ];
    in
    {
      imports = modules;
      environment.systemPackages = with pkgs; [
        yt-dlp
        sound-theme-freedesktop
        ffmpeg
      ];
    }
  );
}
