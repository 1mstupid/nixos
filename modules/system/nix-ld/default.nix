{moduleWithSystem, ...}: {
  flake.nixosModules.nix-ld = moduleWithSystem (
    {pkgs, ...}: {
      programs = {
        nix-ld = {
          enable = true;
          libraries = with pkgs; [
            util-linux
            stdenv.cc.cc
            zlib
            libusb1
            udev
            openssl
            libjpeg
            minizip
            hunspell
            lz4
            xxhash
            tomlplusplus
            kdePackages.kcoreaddons

            libX11
            libXdamage
            libXfixes
            libXtst
            libXcomposite
            libXcursor
            libXrandr
            libXi
            libXext
            libxcb
            libxkbcommon

            wayland
            libva
            libvdpau
            libdrm

            dbus
            zenity

            # Text & GLib/GTK stack
            pango
            cairo
            glib
            fontconfig
            harfbuzz

            # Media & codecs
            ffmpeg
            libopus
            openh264
            libvpx
            rnnoise
            openal

            # Qt 6
            qt6.qtbase
            qt6.qtdeclarative
            qt6.qtsvg
            qt6.qtwayland
          ];
        };
      };
    }
  );
}
