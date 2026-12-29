{...}: {
  flake.nixosModules.miniflux = {pkgs, ...}: let
    minifluxUrl = "http://127.0.0.1:8085";
    credsFile = "/var/lib/miniflux/admin-credentials";
    tokenStateFile = "/home/waltz/.local/state/lumin/miniflux.json";
    minifluxYt = import ../../../packages/miniflux-yt.nix {inherit pkgs;};

    initCredsScript = pkgs.writeShellScript "miniflux-init-creds" ''
      set -euo pipefail

      creds_file="${credsFile}"
      creds_dir="$(${pkgs.coreutils}/bin/dirname "$creds_file")"

      ${pkgs.coreutils}/bin/install -d -m 0700 -o root -g root "$creds_dir"

      if [ ! -s "$creds_file" ]; then
        tmp_file="$(${pkgs.coreutils}/bin/mktemp "$creds_dir/.admin-credentials.XXXXXX")"
        ${pkgs.coreutils}/bin/chmod 0600 "$tmp_file"
        password="$(${pkgs.openssl}/bin/openssl rand -hex 24)"
        printf 'ADMIN_USERNAME=waltz\nADMIN_PASSWORD=%s\n' "$password" > "$tmp_file"
        ${pkgs.coreutils}/bin/mv -f "$tmp_file" "$creds_file"
      fi

      ${pkgs.coreutils}/bin/chmod 0600 "$creds_file"
    '';

    bootstrapTokenScript =
      pkgs.writers.writePython3 "miniflux-bootstrap-token" {
        doCheck = false;
      } ''
        import base64
        import json
        import os
        import pwd
        import grp
        import sys
        import time
        import urllib.error
        import urllib.request
        from pathlib import Path

        BASE_URL = "${minifluxUrl}"
        CREDS_FILE = Path("${credsFile}")
        STATE_FILE = Path("${tokenStateFile}")
        KEY_DESCRIPTION = "quickshell-rss"
        TARGET_USER = "waltz"
        TARGET_GROUP = "users"


        def has_valid_token(path: Path) -> bool:
            if not path.is_file():
                return False
            try:
                data = json.loads(path.read_text(encoding="utf-8"))
            except (OSError, json.JSONDecodeError):
                return False
            token = data.get("token")
            return isinstance(token, str) and len(token.strip()) > 0


        def wait_for_healthcheck(timeout_sec: int = 60) -> None:
            deadline = time.monotonic() + timeout_sec
            health_url = f"{BASE_URL}/healthcheck"
            last_err = None
            while time.monotonic() < deadline:
                try:
                    with urllib.request.urlopen(health_url, timeout=2) as resp:
                        if resp.status == 200:
                            return
                except Exception as exc:
                    last_err = exc
                time.sleep(1)
            raise RuntimeError(f"Miniflux healthcheck did not pass in {timeout_sec}s: {last_err}")


        def read_admin_creds(path: Path) -> tuple[str, str]:
            env = {}
            for line in path.read_text(encoding="utf-8").splitlines():
                line = line.strip()
                if not line or line.startswith("#") or "=" not in line:
                    continue
                k, v = line.split("=", 1)
                env[k.strip()] = v.strip()
            username = env.get("ADMIN_USERNAME")
            password = env.get("ADMIN_PASSWORD")
            if not username or not password:
                raise RuntimeError(f"Missing ADMIN_USERNAME or ADMIN_PASSWORD in {path}")
            return username, password


        def basic_auth_header(username: str, password: str) -> str:
            raw = f"{username}:{password}".encode("utf-8")
            return "Basic " + base64.b64encode(raw).decode("ascii")


        def create_or_fetch_api_key(username: str, password: str) -> str:
            auth = basic_auth_header(username, password)
            headers = {
                "Authorization": auth,
                "Content-Type": "application/json",
                "Accept": "application/json",
            }

            req = urllib.request.Request(
                f"{BASE_URL}/v1/api-keys",
                data=json.dumps({"description": KEY_DESCRIPTION}).encode("utf-8"),
                headers=headers,
                method="POST",
            )
            try:
                with urllib.request.urlopen(req, timeout=10) as resp:
                    data = json.loads(resp.read().decode("utf-8"))
                    if data.get("token"):
                        return data["token"]
            except urllib.error.HTTPError as exc:
                if exc.code != 400:
                    body = exc.read().decode("utf-8", errors="replace")
                    raise RuntimeError(f"POST /v1/api-keys failed ({exc.code}): {body}") from exc

            # If the key description already exists, fetch and reuse its token
            list_req = urllib.request.Request(
                f"{BASE_URL}/v1/api-keys",
                headers={"Authorization": auth, "Accept": "application/json"},
                method="GET",
            )
            with urllib.request.urlopen(list_req, timeout=10) as resp:
                keys = json.loads(resp.read().decode("utf-8"))
            if isinstance(keys, list):
                for key in keys:
                    if isinstance(key, dict) and key.get("description") == KEY_DESCRIPTION and key.get("token"):
                        return key["token"]

            raise RuntimeError("Failed to create or locate Miniflux API key")


        def write_state_atomically(token: str) -> None:
            uid = pwd.getpwnam(TARGET_USER).pw_uid
            gid = grp.getgrnam(TARGET_GROUP).gr_gid

            # Ensure parent directories exist with proper ownership
            home_dir = Path(pwd.getpwnam(TARGET_USER).pw_dir)
            for rel in (".local", ".local/state", ".local/state/lumin"):
                d = home_dir / rel
                if not d.exists():
                    d.mkdir(mode=0o755, exist_ok=True)
                    os.chown(d, uid, gid)

            payload = json.dumps({"url": BASE_URL, "token": token}, indent=2) + "\n"
            tmp_path = STATE_FILE.parent / f".{STATE_FILE.name}.tmp.{os.getpid()}"
            fd = os.open(tmp_path, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
            try:
                with os.fdopen(fd, "w", encoding="utf-8") as f:
                    f.write(payload)
                os.chown(tmp_path, uid, gid)
                os.chmod(tmp_path, 0o600)
                os.replace(tmp_path, STATE_FILE)
            except Exception:
                if tmp_path.exists():
                    tmp_path.unlink(missing_ok=True)
                raise


        def main() -> int:
            if has_valid_token(STATE_FILE):
                return 0

            wait_for_healthcheck()
            username, password = read_admin_creds(CREDS_FILE)
            token = create_or_fetch_api_key(username, password)
            write_state_atomically(token)
            return 0


        if __name__ == "__main__":
            sys.exit(main())
      '';
  in {
    services.miniflux = {
      enable = true;
      createDatabaseLocally = true;
      adminCredentialsFile = credsFile;

      config = {
        LISTEN_ADDR = "127.0.0.1:8085";
        BASE_URL = minifluxUrl;
        CREATE_ADMIN = 1;
        FETCH_YOUTUBE_WATCH_TIME = "1";
        POLLING_FREQUENCY = "30";
        BATCH_SIZE = "50";
        CLEANUP_FREQUENCY_HOURS = "24";
        CLEANUP_ARCHIVE_READ_DAYS = "60";
        MEDIA_PROXY_MODE = "none";
        HTTP_CLIENT_USER_AGENT = "Mozilla/5.0 (X11; Linux x86_64; rv:136.0) Gecko/20100101 Firefox/136.0";
      };
    };

    systemd.services.miniflux-init-creds = {
      description = "Initialize Miniflux admin credentials";
      before = ["miniflux.service"];
      requiredBy = ["miniflux.service"];

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        UMask = "0077";
        ExecStart = initCredsScript;
      };
    };

    systemd.services.miniflux-bootstrap-token = {
      description = "Bootstrap Miniflux API token for local Quickshell RSS client";
      after = ["miniflux.service"];
      wants = ["miniflux.service"];
      wantedBy = ["multi-user.target"];

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = bootstrapTokenScript;
      };
    };

    environment.systemPackages = [
      minifluxYt
    ];
  };
}
