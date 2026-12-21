{
  inputs,
  moduleWithSystem,
  ...
}: {
  flake.nixosModules.ghostty = moduleWithSystem (
    {self'}: {
      environment.systemPackages = with self'.packages; [
        ghostty
      ];

      systemd.user.services."app-com.mitchellh.ghostty" = {
        description = "Ghostty";
        after = ["graphical-session.target" "dbus.socket"];
        requires = ["dbus.socket"];
        wantedBy = ["graphical-session.target"];
        restartIfChanged = false;

        serviceConfig = {
          Type = "dbus";
          BusName = "com.mitchellh.ghostty";
          ReloadSignal = "SIGUSR2";
          ExecStart = "${self'.packages.ghostty}/bin/ghostty --gtk-single-instance=true --initial-window=false";
          Restart = "on-failure";
        };
      };
    }
  );

  perSystem = {
    pkgs,
    self',
    ...
  }: {
    packages.ghostty = inputs.wrappers.wrappers.ghostty.wrap {
      inherit pkgs;
      settings = {
        "config-file" = "?/home/waltz/.cache/wallpaper-theme/current-theme.ghostty";
        "background-opacity" = 1;
        "background-blur" = 0;
        "confirm-close-surface" = false;
        "gtk-single-instance" = true;
        "quit-after-last-window-closed" = false;

        command = "${self'.packages.zsh}/bin/zsh";

        "window-padding-x" = 20;
        "window-padding-y" = 15;
        "window-padding-balance" = true;
        "window-decoration" = true;
        "window-padding-color" = "extend";

        "font-family" = "UDEV Gothic NF";
        "font-family-bold" = "UDEV Gothic NF";
        "font-family-italic" = "UDEV Gothic NF";
        "font-family-bold-italic" = "UDEV Gothic NF";
        "font-size" = 12;

        "copy-on-select" = "clipboard";

        keybind = [
          "clear"
          "ctrl+shift+page_up=increase_font_size:1"
          "ctrl+shift+page_down=decrease_font_size:1"
          "ctrl+shift+home=reset_font_size"
          "ctrl+shift+c=copy_to_clipboard"
          "ctrl+shift+v=paste_from_clipboard"
          "ctrl+shift+r=reload_config"
          "shift+page_up=scroll_page_up"
          "shift+page_down=scroll_page_down"
          "f11=toggle_fullscreen"
        ];

        "app-notifications" = "no-clipboard-copy, no-config-reload";
      };
    };
  };
}
