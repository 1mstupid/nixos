{pkgs, ...}:
pkgs.writers.writePython3Bin "miniflux-yt" {
  doCheck = false;
} (builtins.readFile ./miniflux-yt.py)
