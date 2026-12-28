#!/usr/bin/env python3

import argparse
import re
import shutil
from pathlib import Path

from mutagen import File

AUDIO_EXTENSIONS = {
    ".mp3", ".flac", ".ogg", ".opus",
    ".m4a", ".aac", ".wav", ".wma",
}


def tag(audio, name):
    value = audio.get(name, [])

    if isinstance(value, (list, tuple)):
        value = value[0] if value else ""

    return str(value).strip() if value else ""


def clean(value):
    value = re.sub(r'[<>:"/\\|?*\x00-\x1f]', "_", value)
    value = value.strip(" .")

    return value or "Unknown"


def clean_artist(artist_str):
    if not artist_str:
        return "Unknown Artist"

    parts = [
        part.strip()
        for part in re.split(r",\s*", artist_str)
        if part.strip()
    ]

    seen = set()
    unique = []

    for part in parts:
        key = part.casefold()

        if key not in seen:
            seen.add(key)
            unique.append(part)

    return ", ".join(unique) if unique else "Unknown Artist"


def find_artist_dir(root, artist):
    """Reuse an existing artist directory, ignoring case."""

    artist = clean(clean_artist(artist))
    wanted = artist.casefold()

    for directory in root.iterdir():
        if directory.is_dir() and directory.name.casefold() == wanted:
            return directory

    return root / artist


def unique_destination(path):
    if not path.exists():
        return path

    counter = 2

    while True:
        candidate = path.with_name(
            f"{path.stem} ({counter}){path.suffix}"
        )

        if not candidate.exists():
            return candidate

        counter += 1


def organize_file(source, root, apply):
    audio = File(source, easy=True)

    if audio is None:
        raise ValueError("Unsupported audio metadata")

    raw_artist = (
        tag(audio, "artist")
        or tag(audio, "albumartist")
        or "Unknown Artist"
    )

    artist = clean_artist(raw_artist)
    artist_dir = find_artist_dir(root, artist)

    title = clean(tag(audio, "title") or source.stem)

    track = tag(audio, "tracknumber")
    track = track.split("/")[0].strip()

    prefix = f"{int(track):02d} - " if track.isdigit() else ""

    filename = prefix + title + source.suffix.lower()
    destination = artist_dir / filename

    # Already organized.
    if source.resolve() == destination.resolve():
        print(f"OK: {source.name}")
        return False

    destination = unique_destination(destination)

    print(f"{source.name}")
    print(f"  -> {destination.relative_to(root)}")

    if apply:
        artist_dir.mkdir(parents=True, exist_ok=True)
        shutil.move(str(source), str(destination))

    return True


def main():
    parser = argparse.ArgumentParser(
        description="Organize downloaded music into existing artist directories."
    )

    parser.add_argument(
        "directory",
        nargs="?",
        default=str(Path.home() / "Music"),
        help="Music library directory",
    )

    parser.add_argument(
        "--apply",
        action="store_true",
        help="Actually move files (default: dry-run)",
    )

    args = parser.parse_args()

    root = Path(args.directory).expanduser().resolve()

    if not root.is_dir():
        raise SystemExit(f"Directory not found: {root}")

    # Only process files directly inside the root.
    # Existing artist directories are left untouched.
    files = sorted(
        (
            path for path in root.iterdir()
            if path.is_file()
            and path.suffix.lower() in AUDIO_EXTENSIONS
        ),
        key=lambda path: path.name.casefold(),
    )

    moved = 0
    skipped = 0

    print(f"Music directory: {root}")
    print(f"Files found: {len(files)}")
    print()

    for source in files:
        try:
            if organize_file(source, root, args.apply):
                moved += 1

        except Exception as error:
            print(f"ERROR: {source.name}: {error}")
            skipped += 1

    print("\nFinished.")
    print(f"Files organized: {moved}")
    print(f"Files skipped/errors: {skipped}")

    if not args.apply:
        print("\nDRY RUN: Nothing was changed.")
        print("Run again with --apply to organize your music.")


if __name__ == "__main__":
    main()
