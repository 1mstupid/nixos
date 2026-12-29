import argparse
import json
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

DEFAULT_CONFIG_PATH = Path("/home/waltz/.local/state/lumin/miniflux.json")
USER_AGENT = (
    "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
)

CHANNEL_ID_RE = re.compile(r"^UC[A-Za-z0-9_-]{22}$")
YT_HOSTS = {
    "youtube.com",
    "www.youtube.com",
    "m.youtube.com",
    "music.youtube.com",
    "youtu.be",
    "www.youtu.be",
}


class MinifluxError(RuntimeError):
    pass


def normalize_url(url: str) -> str:
    parsed = urllib.parse.urlsplit(url.strip())
    scheme = parsed.scheme or "https"
    hostname = parsed.hostname.encode("idna").decode("ascii") if parsed.hostname else ""
    netloc = hostname
    if parsed.port:
        netloc = f"{netloc}:{parsed.port}"
    if parsed.username:
        userinfo = urllib.parse.quote(parsed.username, safe="")
        if parsed.password:
            userinfo += f":{urllib.parse.quote(parsed.password, safe='')}"
        netloc = f"{userinfo}@{netloc}"

    path = urllib.parse.quote(parsed.path, safe="/:@!$&'()*+,;=-._~%")
    query = urllib.parse.quote(parsed.query, safe="=&/:@!$'()*+,;-._~%")
    fragment = urllib.parse.quote(parsed.fragment, safe="/:@!$&'()*+,;=-._~%")
    return urllib.parse.urlunsplit((scheme, netloc, path, query, fragment))


def load_credentials(
    config_path: Path, url_override: str | None, token_override: str | None
) -> tuple[str, str]:
    url = url_override
    token = token_override

    if (not url or not token) and config_path.is_file():
        try:
            data = json.loads(config_path.read_text(encoding="utf-8-sig"))
        except (OSError, json.JSONDecodeError) as exc:
            raise MinifluxError(f"Failed to read config {config_path}: {exc}") from exc
        if not url:
            url = data.get("url")
        if not token:
            token = data.get("token")

    if not url:
        raise MinifluxError(
            f"Miniflux URL not found. Pass --url or configure {config_path}."
        )
    if not token:
        raise MinifluxError(
            f"Miniflux API token not found. Pass --token or configure {config_path}."
        )

    return url.rstrip("/"), token


def api_request(
    base_url: str,
    token: str,
    method: str,
    path: str,
    payload: dict | None = None,
) -> dict | list:
    req_url = normalize_url(f"{base_url}{path}")
    data = (
        json.dumps(payload, ensure_ascii=False).encode("utf-8")
        if payload is not None
        else None
    )
    headers = {
        "X-Auth-Token": token,
        "Accept": "application/json",
    }
    if data is not None:
        headers["Content-Type"] = "application/json; charset=utf-8"

    req = urllib.request.Request(req_url, data=data, headers=headers, method=method)
    try:
        with urllib.request.urlopen(req, timeout=20) as resp:
            charset = resp.headers.get_content_charset() or "utf-8"
            body = resp.read().decode(charset, errors="replace")
            return json.loads(body) if body else {}
    except urllib.error.HTTPError as exc:
        err_charset = exc.headers.get_content_charset() or "utf-8"
        err_body = exc.read().decode(err_charset, errors="replace").strip()
        raise MinifluxError(
            f"Miniflux API {method} {path} failed (HTTP {exc.code}): {err_body}"
        ) from exc
    except urllib.error.URLError as exc:
        raise MinifluxError(f"Could not connect to Miniflux at {req_url}: {exc}") from exc


def is_youtube_input(raw: str) -> bool:
    s = raw.strip()
    if s.startswith("@") or CHANNEL_ID_RE.match(s):
        return True
    parsed = urllib.parse.urlparse(s if "://" in s else f"https://{s}")
    host = (parsed.hostname or "").lower()
    return host in YT_HOSTS


def fetch_html(url: str) -> str:
    safe_url = normalize_url(url)
    req = urllib.request.Request(
        safe_url,
        headers={
            "User-Agent": USER_AGENT,
            "Accept-Language": "en-US,en;q=0.9,ja;q=0.8,zh;q=0.7,ko;q=0.6",
            "Cookie": "CONSENT=YES+cb.20210328-17-p0.en+FX+667",
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=20) as resp:
            charset = resp.headers.get_content_charset() or "utf-8"
            return resp.read().decode(charset, errors="replace")
    except urllib.error.URLError as exc:
        raise MinifluxError(f"Failed to fetch {url}: {exc}") from exc


def extract_channel_id_from_html(html: str) -> str | None:
    patterns = [
        r'https://www\.youtube\.com/feeds/videos\.xml\?channel_id=(UC[A-Za-z0-9_-]{22})',
        r'<meta\s+itemprop="identifier"\s+content="(UC[A-Za-z0-9_-]{22})"',
        r'<meta\s+itemprop="channelId"\s+content="(UC[A-Za-z0-9_-]{22})"',
        r'"externalId"\s*:\s*"(UC[A-Za-z0-9_-]{22})"',
        r'"channelId"\s*:\s*"(UC[A-Za-z0-9_-]{22})"',
        r'"browseId"\s*:\s*"(UC[A-Za-z0-9_-]{22})"',
    ]
    for pattern in patterns:
        match = re.search(pattern, html)
        if match:
            return match.group(1)
    return None


def resolve_youtube_rss(raw: str) -> str:
    s = raw.strip()
    if not s:
        raise MinifluxError("Empty URL or handle.")

    if CHANNEL_ID_RE.match(s):
        return f"https://www.youtube.com/feeds/videos.xml?channel_id={s}"

    if s.startswith("@"):
        target_url = normalize_url(f"https://www.youtube.com/{s}")
    else:
        target_url = normalize_url(s if "://" in s else f"https://{s}")

    parsed = urllib.parse.urlparse(target_url)
    host = (parsed.hostname or "").lower()
    if host not in YT_HOSTS:
        raise MinifluxError(f"Not a YouTube URL or handle: {raw}")

    query = urllib.parse.parse_qs(parsed.query)
    path = parsed.path.rstrip("/")

    if path == "/feeds/videos.xml":
        if "channel_id" in query or "playlist_id" in query or "user" in query:
            return target_url
        raise MinifluxError(f"Invalid YouTube RSS feed URL: {raw}")

    # Direct channel URL: /channel/UC...
    channel_match = re.match(r"^/channel/(UC[A-Za-z0-9_-]{22})(?:/.*)?$", path)
    if channel_match:
        return f"https://www.youtube.com/feeds/videos.xml?channel_id={channel_match.group(1)}"

    # Direct playlist URL: /playlist?list=...
    if path == "/playlist" and "list" in query and query["list"][0]:
        playlist_id = query["list"][0]
        return f"https://www.youtube.com/feeds/videos.xml?playlist_id={playlist_id}"

    # Handle, custom URL, video URL, or youtu.be short URL: fetch HTML to find channel_id
    html = fetch_html(target_url)
    channel_id = extract_channel_id_from_html(html)
    if not channel_id:
        raise MinifluxError(f"Could not resolve YouTube channel ID from: {raw}")

    return f"https://www.youtube.com/feeds/videos.xml?channel_id={channel_id}"


def ensure_category(base_url: str, token: str, title: str) -> int:
    categories = api_request(base_url, token, "GET", "/v1/categories")
    if isinstance(categories, list):
        for cat in categories:
            if isinstance(cat, dict) and cat.get("title") == title:
                return int(cat["id"])
        for cat in categories:
            if isinstance(cat, dict) and str(cat.get("title", "")).lower() == title.lower():
                return int(cat["id"])

    created = api_request(base_url, token, "POST", "/v1/categories", {"title": title})
    if not isinstance(created, dict) or "id" not in created:
        raise MinifluxError(f"Unexpected response creating category '{title}': {created}")
    return int(created["id"])


def subscribe_feed(
    base_url: str, token: str, raw_target: str, category: str
) -> dict:
    if is_youtube_input(raw_target):
        feed_url = resolve_youtube_rss(raw_target)
    elif raw_target.startswith(("http://", "https://")):
        feed_url = normalize_url(raw_target)
    else:
        feed_url = resolve_youtube_rss(raw_target)

    category_id = ensure_category(base_url, token, category)
    result = api_request(
        base_url,
        token,
        "POST",
        "/v1/feeds",
        {"feed_url": feed_url, "category_id": category_id},
    )
    return {
        "input": raw_target,
        "feed_url": feed_url,
        "category": category,
        "category_id": category_id,
        "response": result,
    }


def cmd_resolve(args: argparse.Namespace) -> int:
    feed_url = resolve_youtube_rss(args.target)
    print(feed_url)
    return 0


def cmd_add(args: argparse.Namespace) -> int:
    base_url, token = load_credentials(args.config, args.url, args.token)
    targets = [t.strip() for t in args.targets if t.strip()]
    if len(targets) == 1:
        result = subscribe_feed(base_url, token, targets[0], args.category)
        print(json.dumps(result, indent=2, ensure_ascii=False))
        return 0

    results = []
    errors = []
    for target in targets:
        try:
            res = subscribe_feed(base_url, token, target, args.category)
            results.append(res)
            print(json.dumps(res, ensure_ascii=False))
        except MinifluxError as exc:
            errors.append({"input": target, "error": str(exc)})
            print(f"ERROR [{target}]: {exc}", file=sys.stderr)

    if errors:
        print(
            f"Completed with {len(results)} succeeded, {len(errors)} failed.",
            file=sys.stderr,
        )
        return 1
    return 0


def cmd_list(args: argparse.Namespace) -> int:
    base_url, token = load_credentials(args.config, args.url, args.token)
    feeds = api_request(base_url, token, "GET", "/v1/feeds")
    if not isinstance(feeds, list):
        raise MinifluxError(f"Unexpected response from /v1/feeds: {feeds}")

    yt_feeds = []
    for feed in feeds:
        if not isinstance(feed, dict):
            continue
        feed_url = str(feed.get("feed_url", ""))
        site_url = str(feed.get("site_url", ""))
        cat_title = str((feed.get("category") or {}).get("title", ""))
        if (
            "youtube.com/feeds/videos.xml" in feed_url
            or "youtube.com" in site_url
            or cat_title.lower() == "youtube"
        ):
            yt_feeds.append(feed)

    if args.json:
        print(json.dumps(yt_feeds, indent=2, ensure_ascii=False))
    else:
        for feed in yt_feeds:
            fid = feed.get("id", "?")
            title = feed.get("title", "")
            furl = feed.get("feed_url", "")
            cat = (feed.get("category") or {}).get("title", "")
            print(f"[{fid}] {title} ({cat}) - {furl}")
    return 0


def cmd_import(args: argparse.Namespace) -> int:
    base_url, token = load_credentials(args.config, args.url, args.token)
    if args.file == "-":
        lines = sys.stdin.read().splitlines()
    else:
        path = Path(args.file)
        if not path.is_file():
            raise MinifluxError(f"Import file not found: {path}")
        lines = path.read_text(encoding="utf-8-sig").splitlines()

    results = []
    errors = []
    for line in lines:
        entry = line.strip()
        if not entry or entry.startswith("#"):
            continue
        try:
            res = subscribe_feed(base_url, token, entry, args.category)
            results.append(res)
            print(json.dumps(res, ensure_ascii=False))
        except MinifluxError as exc:
            errors.append({"input": entry, "error": str(exc)})
            print(f"ERROR [{entry}]: {exc}", file=sys.stderr)

    if errors:
        print(
            f"Completed with {len(results)} succeeded, {len(errors)} failed.",
            file=sys.stderr,
        )
        return 1
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="miniflux-yt",
        description="Resolve YouTube URLs/handles to native RSS feeds and manage Miniflux subscriptions.",
    )
    parser.add_argument(
        "--config",
        type=Path,
        default=DEFAULT_CONFIG_PATH,
        help=f"Path to Miniflux JSON config (default: {DEFAULT_CONFIG_PATH})",
    )
    parser.add_argument("--url", help="Override Miniflux base URL")
    parser.add_argument("--token", help="Override Miniflux API token")

    sub = parser.add_subparsers(dest="command", required=True)

    p_resolve = sub.add_parser(
        "resolve",
        help="Resolve a YouTube @handle, channel, playlist, or video URL to a native RSS feed URL",
    )
    p_resolve.add_argument("target", help="YouTube @handle, channel, playlist, or video URL")
    p_resolve.set_defaults(func=cmd_resolve)

    p_add = sub.add_parser(
        "add",
        help="Resolve one or more YouTube targets (or direct RSS URLs) and subscribe in Miniflux",
    )
    p_add.add_argument(
        "targets",
        nargs="+",
        help="One or more YouTube @handles/URLs or direct RSS feed URLs",
    )
    p_add.add_argument(
        "--category",
        default="YouTube",
        help="Miniflux category name (default: YouTube)",
    )
    p_add.set_defaults(func=cmd_add)

    p_list = sub.add_parser("list", help="List subscribed YouTube feeds in Miniflux")
    p_list.add_argument("--json", action="store_true", help="Output raw JSON")
    p_list.set_defaults(func=cmd_list)

    p_import = sub.add_parser(
        "import",
        help="Bulk-subscribe YouTube URLs/handles from a file (one per line)",
    )
    p_import.add_argument("file", help="Path to text file (or '-' for stdin)")
    p_import.add_argument(
        "--category",
        default="YouTube",
        help="Miniflux category name (default: YouTube)",
    )
    p_import.set_defaults(func=cmd_import)

    return parser


def main(argv: list[str] | None = None) -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    if hasattr(sys.stderr, "reconfigure"):
        sys.stderr.reconfigure(encoding="utf-8", errors="replace")
    if hasattr(sys.stdin, "reconfigure"):
        sys.stdin.reconfigure(encoding="utf-8", errors="replace")

    parser = build_parser()
    args = parser.parse_args(argv)
    try:
        return args.func(args)
    except MinifluxError as exc:
        print(f"error: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
