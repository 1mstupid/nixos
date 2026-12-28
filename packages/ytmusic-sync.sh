set -euo pipefail

MUSIC_DIR="${MUSIC_DIR:-$HOME/Music/youtube}"
PLAYLISTS="${PLAYLISTS:-$HOME/Music/playlists.txt}"
AUDIO_FMT="${AUDIO_FMT:-m4a}"

ARCHIVE="$MUSIC_DIR/.downloaded.txt"

mkdir -p "$MUSIC_DIR"

sync_playlist() {
    local url="$1"

    echo
    echo ">>> Syncing: $url"

    local args=(
        --yes-playlist
        --ignore-errors
        --no-overwrites
        --download-archive "$ARCHIVE"

        --format "bestaudio/best"
        --extract-audio
        --audio-format "$AUDIO_FMT"
        --audio-quality 0

        --embed-metadata
        --embed-thumbnail
        --convert-thumbnails jpg

        --sleep-interval 1
        --max-sleep-interval 3

        # Download temporarily into the music root.
        --output "$MUSIC_DIR/%(title)s [%(id)s].%(ext)s"
    )

    if [[ -n "${COOKIES:-}" ]]; then
        args+=(--cookies-from-browser "$COOKIES")
    fi

    if ! yt-dlp "${args[@]}" "$url"; then
        echo "!!! Some items failed in: $url"
    fi
}

# Accept playlist URLs as command-line arguments.
if [[ $# -gt 0 ]]; then
    for url in "$@"; do
        sync_playlist "$url"
    done
else
    if [[ ! -f "$PLAYLISTS" ]]; then
        echo "No playlist file at: $PLAYLISTS"
        exit 1
    fi

    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%%#*}"
        line="$(echo "$line" | xargs || true)"

        [[ -z "$line" ]] && continue

        sync_playlist "$line"
    done < "$PLAYLISTS"
fi

echo
echo ">>> Downloads complete."
echo ">>> Organizing downloaded music..."
organize-music "$MUSIC_DIR" --apply

if [[ $# -eq 0 ]]; then
    echo
    echo ">>> Importing playlists..."
    MUSIC_DIR="$MUSIC_DIR" PLAYLISTS="$PLAYLISTS" import-playlists
fi

echo
echo ">>> Done."
