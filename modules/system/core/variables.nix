{...}: {
  flake.nixosModules.variables = {pkgs, ...}: {
    environment.sessionVariables = {
      NIX_REMOTE = "daemon";
      GH_CONFIG_DIR = "$HOME/.local/state/gh";
      NH_FLAKE = "$HOME/Projects/nixos";
      PULSE_COOKIE = "$HOME/.cache/pulse-cookie";
      NO_AT_BRIDGE = "0";
      GTK_A11Y = "atspi";

      XDG_DATA_DIRS = [
        "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}"
      ];
    };

    xdg.portal = {
      enable = true;

      extraPortals = with pkgs; [
        xdg-desktop-portal-gtk

        (runCommandLocal "nautilus-portal" {} ''
          mkdir -p $out/share/xdg-desktop-portal/portals

          cat > $out/share/xdg-desktop-portal/portals/nautilus.portal <<EOF
          [portal]
          DBusName=org.gnome.Nautilus
          Interfaces=org.freedesktop.impl.portal.FileChooser
          EOF
        '')
      ];

      config = {
        common = {
          default = ["gtk"];
          "org.freedesktop.impl.portal.FileChooser" = ["nautilus"];
        };
        Hyprland = {
          default = ["gtk"];
          "org.freedesktop.impl.portal.FileChooser" = ["nautilus"];
        };

        umbriel = {
          default = ["gtk"];
          "org.freedesktop.impl.portal.FileChooser" = ["nautilus"];
        };
      };
    };

    xdg.mime = {
      enable = true;
      defaultApplications = {
        "inode/directory" = "org.gnome.Nautilus.desktop";

        # Documents
        "application/pdf" = "sioyek.desktop";
        "application/epub+zip" = "sioyek.desktop";
        "application/x-mobipocket-ebook" = "sioyek.desktop";
        "application/x-fictionbook+xml" = "sioyek.desktop";
        "application/x-cbz" = "sioyek.desktop";
        "application/x-cbr" = "sioyek.desktop";
        "application/x-cb7" = "sioyek.desktop";
        "application/x-cbt" = "sioyek.desktop";
        "application/x-djvu" = "sioyek.desktop";
        "image/vnd.djvu" = "sioyek.desktop";

        # Images
        "image/gif" = "imv.desktop";
        "image/jpeg" = "imv.desktop";
        "image/png" = "imv.desktop";
        "image/svg+xml" = "nvim.desktop";
        "image/webp" = "imv.desktop";

        # Audio
        "audio/aac" = "mpc.desktop";
        "audio/ac3" = "mpc.desktop";
        "audio/m3u" = "mpc.desktop";
        "audio/flac" = "mpc.desktop";
        "audio/mp4" = "mpc.desktop";
        "audio/m4a" = "mpc.desktop";
        "audio/mpeg" = "mpc.desktop";
        "audio/ogg" = "mpc.desktop";
        "audio/opus" = "mpc.desktop";
        "audio/wav" = "mpc.desktop";
        "audio/x-aiff" = "mpc.desktop";
        "audio/x-m4a" = "mpc.desktop";
        "audio/x-matroska" = "mpc.desktop";
        "audio/x-ms-wma" = "mpc.desktop";
        "audio/x-wav" = "mpc.desktop";
        "audio/webm" = "mpc.desktop";

        # Video
        "video/3gpp" = "mpv.desktop";
        "video/3gpp2" = "mpv.desktop";
        "video/mp2t" = "mpv.desktop";
        "video/mp4" = "mpv.desktop";
        "video/mpeg" = "mpv.desktop";
        "video/ogg" = "mpv.desktop";
        "video/quicktime" = "mpv.desktop";
        "video/webm" = "mpv.desktop";
        "video/x-flv" = "mpv.desktop";
        "video/x-matroska" = "mpv.desktop";
        "video/x-msvideo" = "mpv.desktop";
        "video/x-ms-wmv" = "mpv.desktop";

        "text/plain" = "nvim.desktop";
        "text/markdown" = "nvim.desktop";
        "text/html" = "nvim.desktop";
        "text/css" = "nvim.desktop";
        "text/csv" = "nvim.desktop";
        "text/xml" = "nvim.desktop";
        "text/x-c" = "nvim.desktop";
        "text/x-c++" = "nvim.desktop";
        "text/x-python" = "nvim.desktop";
        "text/x-rust" = "nvim.desktop";
        "text/x-shellscript" = "nvim.desktop";
        "application/json" = "nvim.desktop";
        "application/toml" = "nvim.desktop";
        "application/yaml" = "nvim.desktop";
        "application/x-yaml" = "nvim.desktop";

        # Browser
        "x-scheme-handler/http" = "firefox.desktop";
        "x-scheme-handler/https" = "firefox.desktop";

        # Media handlers
        "x-scheme-handler/mpv" = "mpv-url-handler.desktop";
      };
    };
    environment.etc."xdg/user-dirs.defaults".text = ''
      DESKTOP=Desktop
      DOWNLOAD=Downloads
      DOCUMENTS=Documents
      MUSIC=Music
      PICTURES=Pictures
      VIDEOS=Videos
      TEMPLATES=Templates
      PUBLICSHARE=Public
    '';
  };
}
