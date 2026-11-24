{...}: {
  flake.nixosModules.variables = {pkgs, ...}: {
    environment.sessionVariables = {
      GH_CONFIG_DIR = "$HOME/.local/state/gh";
      NH_FLAKE = "$HOME/Projects/nixos";
      PULSE_COOKIE = "$HOME/.cache/pulse-cookie";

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

        # Images
        "image/gif" = "imv.desktop";
        "image/jpeg" = "imv.desktop";
        "image/png" = "imv.desktop";
        "image/svg+xml" = "nvim.desktop";
        "image/webp" = "imv.desktop";

        # Audio
        "audio/aac" = "mpv.desktop";
        "audio/ac3" = "mpv.desktop";
        "audio/flac" = "mpv.desktop";
        "audio/mp4" = "mpv.desktop";
        "audio/m4a" = "mpv.desktop";
        "audio/mpeg" = "mpv.desktop";
        "audio/ogg" = "mpv.desktop";
        "audio/opus" = "mpv.desktop";
        "audio/wav" = "mpv.desktop";
        "audio/x-aiff" = "mpv.desktop";
        "audio/x-m4a" = "mpv.desktop";
        "audio/x-matroska" = "mpv.desktop";
        "audio/x-ms-wma" = "mpv.desktop";
        "audio/x-wav" = "mpv.desktop";
        "audio/webm" = "mpv.desktop";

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

        # Text and source code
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
        "x-scheme-handler/http" = "helium.desktop";
        "x-scheme-handler/https" = "helium.desktop";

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
