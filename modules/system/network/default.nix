{moduleWithSystem, ...}: {
  flake.nixosModules.network = moduleWithSystem (
    {pkgs, ...}: {
      config,
      lib,
      ...
    }: let
      hostName = config.networking.hostName;
      baseHostsText =
        ''
          127.0.0.1 localhost
          ::1 localhost
          127.0.0.2 ${hostName}
          ::1 ${hostName}
        ''
        + lib.optionalString (config.networking.extraHosts != "") ("\n" + config.networking.extraHosts + "\n");

      hostsBase = pkgs.writeText "focus-dns-hosts-base" baseHostsText;
      hostsBlocked = pkgs.runCommand "focus-dns-hosts-blocked" {} ''
        cat ${hostsBase} > "$out"
        printf '\n# focus-dns blocklist\n' >> "$out"
        cat ${./hosts.txt} >> "$out"
      '';

      focusDns = pkgs.writeShellApplication {
        name = "focus-dns";
        runtimeInputs = [
          pkgs.coreutils
          pkgs.diffutils
          pkgs.jq
          pkgs.systemd
          pkgs.util-linux
        ];
        text = ''
          STATE_DIR="/var/lib/focus-dns"
          STATE_FILE="$STATE_DIR/state.json"
          LOCK_FILE="$STATE_DIR/.lock"
          BOOT_MARKER="/run/focus-dns-booted"
          HOSTS_BASE="${hostsBase}"
          HOSTS_BLOCKED="${hostsBlocked}"
          MAX_BREAKS=2
          MAX_BREAK_MINS=10
          if [ -x /run/current-system/sw/bin/focus-dns ]; then
            SELF="/run/current-system/sw/bin/focus-dns"
          else
            SELF="$0"
          fi

          cmd="''${1:-status}"

          now_ms() {
            date +%s%3N
          }

          # Focus day rolls over at 04:00 local time.
          focus_day() {
            date -d '4 hours ago' +%F
          }

          read_state() {
            local today
            today="$(focus_day)"
            has_breaks_field=0
            if [ -f "$STATE_FILE" ]; then
              mode="$(jq -r '.mode // "active"' "$STATE_FILE" 2>/dev/null || echo active)"
              until_ms="$(jq -r '(.untilMs // 0) | tonumber' "$STATE_FILE" 2>/dev/null || echo 0)"
              break_day="$(jq -r '.breakDay // ""' "$STATE_FILE" 2>/dev/null || echo "")"
              breaks_used="$(jq -r '(.breaksUsed // 0) | tonumber' "$STATE_FILE" 2>/dev/null || echo 0)"
              if jq -e 'has("breaksLeft")' "$STATE_FILE" >/dev/null 2>&1; then
                has_breaks_field=1
              fi
            else
              mode="active"
              until_ms=0
              break_day="$today"
              breaks_used=0
            fi
            case "$mode" in
              active|locked|paused) ;;
              *) mode="active"; until_ms=0 ;;
            esac
            if ! [[ "$until_ms" =~ ^[0-9]+$ ]]; then
              until_ms=0
            fi
            if ! [[ "$breaks_used" =~ ^[0-9]+$ ]]; then
              breaks_used=0
            fi
            if [ "$break_day" != "$today" ]; then
              break_day="$today"
              breaks_used=0
            fi
            if [ "$breaks_used" -ge "$MAX_BREAKS" ]; then
              breaks_left=0
            else
              breaks_left=$(( MAX_BREAKS - breaks_used ))
            fi
          }

          emit_state() {
            local m="$1"
            local u="$2"
            local d="$3"
            local used="$4"
            local left="$5"
            jq -cn \
              --arg mode "$m" \
              --argjson untilMs "$u" \
              --arg breakDay "$d" \
              --argjson breaksUsed "$used" \
              --argjson breaksLeft "$left" \
              '{mode: $mode, untilMs: $untilMs, breakDay: $breakDay, breaksUsed: $breaksUsed, breaksLeft: $breaksLeft}'
          }

          if [ "$cmd" = "status" ]; then
            read_state
            now="$(now_ms)"
            if [ "$mode" != "active" ] && [ "$until_ms" -le "$now" ]; then
              mode="active"
              until_ms=0
            fi
            emit_state "$mode" "$until_ms" "$break_day" "$breaks_used" "$breaks_left"
            exit 0
          fi

          if [ "$(id -u)" -ne 0 ]; then
            echo "focus-dns: must be run as root" >&2
            exit 1
          fi

          mkdir -p "$STATE_DIR"
          chmod 0755 "$STATE_DIR"

          exec 9>"$LOCK_FILE"
          flock -x 9

          write_state() {
            local m="$1"
            local u="$2"
            local d="$3"
            local used="$4"
            local left
            if [ "$used" -ge "$MAX_BREAKS" ]; then
              left=0
            else
              left=$(( MAX_BREAKS - used ))
            fi
            local tmp="$STATE_DIR/.state.json.tmp.$$"
            emit_state "$m" "$u" "$d" "$used" "$left" > "$tmp"
            chmod 0644 "$tmp"
            mv -f "$tmp" "$STATE_FILE"
          }

          install_hosts() {
            local src="$1"
            if [ ! -L /etc/hosts ] && [ -f /etc/hosts ] && cmp -s "$src" /etc/hosts; then
              return 0
            fi
            local tmp="/etc/.focus-dns-hosts.tmp.$$"
            cp -f "$src" "$tmp"
            chmod 0644 "$tmp"
            mv -f "$tmp" /etc/hosts
            resolvectl flush-caches 2>/dev/null || true
          }

          clear_timer() {
            systemctl stop focus-dns-expire.timer focus-dns-expire.service 2>/dev/null || true
            systemctl reset-failed focus-dns-expire.timer focus-dns-expire.service 2>/dev/null || true
          }

          arm_timer() {
            local target_ms="$1"
            local target_sec=$(( (target_ms + 999) / 1000 ))
            local cal
            cal="$(date -u -d "@$target_sec" '+%Y-%m-%d %H:%M:%S UTC')"
            clear_timer
            systemd-run --quiet \
              --unit=focus-dns-expire \
              --description="Reconcile focus-dns state on expiry" \
              --on-calendar="$cal" \
              --timer-property=AccuracySec=1s \
              "$SELF" apply 2>/dev/null || true
          }

          reconcile() {
            local is_boot="$1"
            local raw_day=""
            local raw_used=""
            if [ -f "$STATE_FILE" ]; then
              raw_day="$(jq -r '.breakDay // ""' "$STATE_FILE" 2>/dev/null || echo "")"
              raw_used="$(jq -r '.breaksUsed // ""' "$STATE_FILE" 2>/dev/null || echo "")"
            fi
            read_state
            local prev_mode="$mode"
            local prev_until="$until_ms"
            local now
            now="$(now_ms)"

            if [ "$is_boot" = "1" ] && [ "$mode" = "paused" ]; then
              mode="active"
              until_ms=0
            elif [ "$mode" != "active" ] && [ "$until_ms" -le "$now" ]; then
              mode="active"
              until_ms=0
            fi

            if [ ! -f "$STATE_FILE" ] || [ "$has_breaks_field" -ne 1 ] \
              || [ "$mode" != "$prev_mode" ] || [ "$until_ms" != "$prev_until" ] \
              || [ "$raw_day" != "$break_day" ] || [ "$raw_used" != "$breaks_used" ]; then
              write_state "$mode" "$until_ms" "$break_day" "$breaks_used"
            fi

            if [ "$mode" = "paused" ]; then
              install_hosts "$HOSTS_BASE"
              if [ "$is_boot" = "1" ] || ! systemctl is-active --quiet focus-dns-expire.timer 2>/dev/null; then
                arm_timer "$until_ms"
              fi
            else
              install_hosts "$HOSTS_BLOCKED"
              if [ "$mode" = "locked" ]; then
                if [ "$is_boot" = "1" ] || ! systemctl is-active --quiet focus-dns-expire.timer 2>/dev/null; then
                  arm_timer "$until_ms"
                fi
              else
                clear_timer
              fi
            fi

            emit_state "$mode" "$until_ms" "$break_day" "$breaks_used" "$breaks_left"
          }

          case "$cmd" in
            boot)
              if [ ! -f "$BOOT_MARKER" ]; then
                : > "$BOOT_MARKER"
                reconcile 1
              else
                reconcile 0
              fi
              ;;
            apply)
              reconcile 0
              ;;
            resume)
              read_state
              now="$(now_ms)"
              if [ "$mode" = "locked" ] && [ "$until_ms" -gt "$now" ]; then
                install_hosts "$HOSTS_BLOCKED"
                emit_state "$mode" "$until_ms" "$break_day" "$breaks_used" "$breaks_left"
              else
                write_state "active" 0 "$break_day" "$breaks_used"
                install_hosts "$HOSTS_BLOCKED"
                clear_timer
                emit_state "active" 0 "$break_day" "$breaks_used" "$breaks_left"
              fi
              ;;
            pause)
              mins="''${2:-10}"
              if ! [[ "$mins" =~ ^[0-9]+$ ]] || [ "$mins" -lt 1 ]; then
                echo "focus-dns: pause duration must be a positive integer" >&2
                exit 1
              fi
              if [ "$mins" -gt "$MAX_BREAK_MINS" ]; then
                mins="$MAX_BREAK_MINS"
              fi
              read_state
              now="$(now_ms)"
              if [ "$mode" = "locked" ] && [ "$until_ms" -gt "$now" ]; then
                echo "focus-dns: locked until $until_ms" >&2
                exit 2
              fi
              if [ "$mode" = "paused" ] && [ "$until_ms" -gt "$now" ]; then
                echo "focus-dns: break already active" >&2
                exit 3
              fi
              if [ "$breaks_left" -le 0 ]; then
                echo "focus-dns: no breaks left today" >&2
                exit 4
              fi
              breaks_used=$(( breaks_used + 1 ))
              if [ "$breaks_used" -ge "$MAX_BREAKS" ]; then
                breaks_left=0
              else
                breaks_left=$(( MAX_BREAKS - breaks_used ))
              fi
              target=$(( now + mins * 60000 ))
              write_state "paused" "$target" "$break_day" "$breaks_used"
              install_hosts "$HOSTS_BASE"
              arm_timer "$target"
              emit_state "paused" "$target" "$break_day" "$breaks_used" "$breaks_left"
              ;;
            lock)
              mins="''${2:-60}"
              if ! [[ "$mins" =~ ^[0-9]+$ ]] || [ "$mins" -lt 1 ] || [ "$mins" -gt 480 ]; then
                echo "focus-dns: lock duration must be 1..480 minutes" >&2
                exit 1
              fi
              read_state
              now="$(now_ms)"
              target=$(( now + mins * 60000 ))
              if [ "$mode" = "locked" ] && [ "$until_ms" -gt "$target" ]; then
                target="$until_ms"
              fi
              write_state "locked" "$target" "$break_day" "$breaks_used"
              install_hosts "$HOSTS_BLOCKED"
              arm_timer "$target"
              emit_state "locked" "$target" "$break_day" "$breaks_used" "$breaks_left"
              ;;
            *)
              echo "usage: focus-dns [status|apply|boot|resume|pause <1..10>|lock <1..480>]" >&2
              exit 1
              ;;
          esac
        '';
      };
    in {
      networking.hostName = "waltz";

      networking.networkmanager = {
        enable = true;
        dns = "systemd-resolved";
      };

      networking.firewall = {
        enable = true;
        allowPing = false;
        checkReversePath = "loose";
        allowedTCPPorts = [22000];
        allowedUDPPorts = [22000 21027];
      };
      networking.nameservers = [
        "1.1.1.1"
        "9.9.9.9"
      ];

      services.resolved = {
        enable = true;
        settings.Resolve = {
          DNSSEC = "allow-downgrade";
          DNSOverTLS = "opportunistic";
          FallbackDNS = [
            "9.9.9.9#dns.quad9.net"
            "149.112.112.112#dns.quad9.net"
            "2620:fe::fe#dns.quad9.net"
            "2620:fe::9#dns.quad9.net"
          ];
        };
      };
      systemd.services.NetworkManager-wait-online.enable = false;

      # Managed atomically by focus-dns so hosts.txt can be locked or temporarily paused
      # without rebuilding NixOS, while staying default-on and root-enforced.
      environment.etc.hosts.enable = lib.mkForce false;
      environment.systemPackages = [focusDns];

      security.sudo.extraRules = [
        {
          groups = ["wheel"];
          commands = [
            {
              command = "/run/current-system/sw/bin/focus-dns";
              options = ["NOPASSWD"];
            }
          ];
        }
      ];

      systemd.services.focus-dns-boot = {
        description = "Initialize and reconcile focus-dns blocklist";
        wantedBy = ["multi-user.target"];
        after = ["local-fs.target"];
        restartTriggers = [hostsBase hostsBlocked focusDns];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${focusDns}/bin/focus-dns boot";
          ExecReload = "${focusDns}/bin/focus-dns apply";
        };
      };

      systemd.services.focus-dns-reconcile = {
        description = "Reconcile focus-dns expiry";
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${focusDns}/bin/focus-dns apply";
        };
      };

      systemd.timers.focus-dns-reconcile = {
        description = "Safety timer to reconcile focus-dns breaks and locks";
        wantedBy = ["timers.target"];
        timerConfig = {
          OnBootSec = "1min";
          OnUnitActiveSec = "1min";
          AccuracySec = "5s";
        };
      };
    }
  );
}
