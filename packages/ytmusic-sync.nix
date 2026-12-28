{pkgs, ...}: let
  organizeMusic = pkgs.writers.writePython3Bin "organize-music" {
    libraries = [pkgs.python3Packages.mutagen];
    doCheck = false;
  } (builtins.readFile ./organize-music.py);

  importPlaylists = pkgs.writers.writePython3Bin "import-playlists" {
    libraries = [pkgs.python3Packages.mutagen];
    doCheck = false;
    makeWrapperArgs = [
      "--prefix"
      "PATH"
      ":"
      "${pkgs.yt-dlp}/bin"
    ];
  } (builtins.readFile ./import-playlists.py);

  ytmusicSync = pkgs.writeShellApplication {
    name = "ytmusic-sync";

    runtimeInputs = [
      pkgs.coreutils
      pkgs.findutils
      pkgs.yt-dlp
      pkgs.ffmpeg
      organizeMusic
      importPlaylists
    ];

    text = builtins.readFile ./ytmusic-sync.sh;
  };
in {
  inherit organizeMusic importPlaylists ytmusicSync;
}
