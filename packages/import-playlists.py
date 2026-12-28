#!/usr/bin/env python3

import json
import os
import re
import subprocess
from pathlib import Path

from mutagen.mp4 import MP4

MUSIC_DIR = Path(os.environ.get("MUSIC_DIR", Path.home() / "Music" / "youtube"))
PLAYLISTS_FILE = Path(os.environ.get("PLAYLISTS", Path.home() / "Music" / "playlists.txt"))

# Match MPD's configured playlist_directory.
OUTPUT_DIR = Path.home() / ".local" / "share" / "mpd" / "playlists"

AUDIO_EXTENSIONS = {
    ".m4a", ".mp3", ".opus", ".flac", ".ogg", ".wav"
}

VIDEO_ID_PATTERN = re.compile(
    r"(?:youtube\.com/watch\?v=|youtu\.be/)"
    r"([A-Za-z0-9_-]{11})"
)


def get_video_id(path):
    """Extract the original YouTube ID from embedded metadata."""

    try:
        if path.suffix.lower() == ".m4a":
            audio = MP4(path)

            for tag in ("©cmt", "purl", "©nam"):
                values = audio.get(tag, [])

                for value in values:
                    match = VIDEO_ID_PATTERN.search(str(value))
                    if match:
                        return match.group(1)

            # Check other metadata fields too.
            for values in audio.values():
                match = VIDEO_ID_PATTERN.search(str(values))
                if match:
                    return match.group(1)

    except Exception as exc:
        print(f"Metadata error: {path}: {exc}")

    return None


def safe_filename(name):
    name = re.sub(r'[<>:"/\\|?*]', "_", name)
    return name.strip(" .") or "playlist"


def fetch_playlist(url):
    args = [
        "yt-dlp",
        "--flat-playlist",
        "--dump-single-json",
    ]

    cookies = os.environ.get("COOKIES")

    if cookies:
        args += ["--cookies-from-browser", cookies]

    args.append(url)

    try:
        result = subprocess.run(
            args,
            capture_output=True,
            text=True,
            timeout=180,
        )
    except subprocess.TimeoutExpired:
        print("Playlist retrieval timed out.")
        return None

    if result.returncode != 0:
        print("yt-dlp failed:")
        print(result.stderr[-2000:])
        return None

    try:
        return json.loads(result.stdout)
    except json.JSONDecodeError:
        print("Could not parse playlist JSON.")
        return None


def main():
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

    # Index existing music using embedded YouTube IDs.
    music = {}

    print("Indexing existing music...")

    for path in MUSIC_DIR.rglob("*"):
        if not path.is_file():
            continue

        if path.suffix.lower() not in AUDIO_EXTENSIONS:
            continue

        if OUTPUT_DIR in path.parents:
            continue

        video_id = get_video_id(path)

        if video_id:
            music[video_id] = path

    print(f"Indexed {len(music)} tracks with YouTube IDs.")

    if not music:
        print("No YouTube IDs found. Aborting.")
        return

    if not PLAYLISTS_FILE.exists():
        print(f"Playlist file not found: {PLAYLISTS_FILE}")
        return

    urls = []

    with PLAYLISTS_FILE.open(encoding="utf-8") as f:
        for line in f:
            line = line.split("#", 1)[0].strip()

            if line:
                urls.append(line)

    for url in urls:
        print(f"\nFetching: {url}")

        data = fetch_playlist(url)

        if not data:
            continue

        title = safe_filename(
            data.get("title") or data.get("id") or "playlist"
        )

        # Include playlist ID to avoid title collisions.
        playlist_id = safe_filename(
            data.get("id") or "unknown"
        )

        output = OUTPUT_DIR / f"{title} [{playlist_id}].m3u"

        entries = data.get("entries") or []

        matched = []
        missing = []

        for entry in entries:
            if not entry:
                continue

            video_id = entry.get("id")

            if video_id in music:
                matched.append(music[video_id])
            else:
                missing.append(video_id)

        with output.open("w", encoding="utf-8") as f:
            f.write("#EXTM3U\n")

            for track in matched:
                # Paths relative to MPD music_directory:
                # /home/waltz/Music
                f.write(
                    track.relative_to(
                        Path.home() / "Music"
                    ).as_posix() + "\n"
                )

        print(f"Created: {output.name}")
        print(f"Matched: {len(matched)}/{len(entries)}")

        if missing:
            print(f"Missing tracks: {len(missing)}")

    print("\nPlaylist import complete!")


if __name__ == "__main__":
    main()
