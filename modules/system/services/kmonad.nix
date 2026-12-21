{...}: {
  flake.nixosModules.kmonad = {pkgs, ...}: let
    dev = "/dev/input/by-id/usb-SEMICO_USB_Gaming_Keyboard-event-kbd";
    kmonadRunner = pkgs.writeShellScript "kmonad-runner" ''
      while [ ! -e "${dev}" ]; do
        sleep 1
      done
      exec ${pkgs.kmonad}/bin/kmonad /etc/kmonad/config.kbd
    '';
  in {
    # Automatically restart waltz's user service when the SEMICO keyboard is plugged in
    services.udev.extraRules = ''
      ACTION=="add", SUBSYSTEM=="input", KERNEL=="event*", ENV{ID_SERIAL}=="*SEMICO*", RUN+="${pkgs.systemd}/bin/systemctl --machine=waltz@.host --user restart kmonad.service"
    '';

    environment.etc."kmonad/config.kbd".text = ''
            (defcfg
              input  (device-file "${dev}")
              output (uinput-sink "kmonad output")
              fallthrough true
            )

            (defsrc
              q w e r t y u i o p
              a s d f g h j k l ;
              z x c v b n m , . /
              spc
            )

            (defalias
              ;; Homerow mods
              a_ctl (tap-hold-next-release 250 a lmet)
              s_alt (tap-hold-next-release 250 s lalt)
              d_gui (tap-hold-next-release 250 d lctl)
              f_sft (tap-hold-next-release 250 f lsft)

              j_sft (tap-hold-next-release 250 j rsft)
              k_gui (tap-hold-next-release 250 k rctl)
              l_alt (tap-hold-next-release 250 l lalt)
              scl_ctl (tap-hold-next-release 250 ; rmet)

              q_esc (multi-tap 200 q esc)
              sl_bs (multi-tap 200 / del)

              spc_nav (tap-hold-next-release 200 spc (layer-toggle nav))
              ctrl_bspc (around lctl bspc)
              ctrl_del  (around lctl del)      
      )

            (deflayer base
              q      w   e   r   t   y   u      i      o      p
              @a_ctl @s_alt @d_gui @f_sft g h @j_sft @k_gui @l_alt @scl_ctl
              z      x   c   v   b   n   m      ,      .      /
              @spc_nav
            )

            (deflayer nav
              @ctrl_bspc brdn _    brup _    _    prnt home end  @ctrl_del
              _          _    _    _    _    left down up   rght pgup
              _          _    _    _    _    _    _    caps _    pgdn
              _
            )
    '';

    systemd.user.services.kmonad = {
      description = "KMonad keyboard remapping";
      wantedBy = ["graphical-session.target"];
      partOf = ["graphical-session.target"];

      serviceConfig = {
        ExecStart = "${kmonadRunner}";
        Restart = "on-failure";
        RestartSec = 2;
      };
    };
  };
}
