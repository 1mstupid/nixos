
#!/usr/bin/env bash
set -euo pipefail

music_dir="$(realpath "$HOME/Music")"
playlist_music_dir="$music_dir/youtube"

host="127.0.0.1"
port="6600"
mpc="@MPC@"

status="$("$mpc" status || true)"

if printf '%s\n' "$status" | grep -qE '\[(playing|paused)\]'; then
  was_active=1
else
  was_active=0
fi

mpd_command() {
  local command="$1"

  {
    printf '%s\n' "$command"
    printf 'close\n'
  } | @NC@ "$host" "$port"
}

first_id=""

add_track() {
  local file="$1"
  local relative response id

  file="$(realpath "$file")"

  case "$file" in
    "$music_dir"/*) ;;
    *)
      echo "Skipping file outside music directory: $file" >&2
      return 0
      ;;
  esac

  relative="${file#"$music_dir"/}"

  if [ "$was_active" -eq 1 ]; then
    "$mpc" add "$relative"
  else
    response="$(mpd_command "addid \"$relative\"")"

    id="$(printf '%s\n' "$response" |
      sed -n 's/^Id: //p' |
      head -n1)"

    if [ -n "$id" ] && [ -z "$first_id" ]; then
      first_id="$id"
    fi
  fi
}

add_playlist() {
  local playlist="$1"
  local playlist_dir line entry

  playlist="$(realpath "$playlist")"
  playlist_dir="$(dirname "$playlist")"

  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      ''|\#*) continue ;;
    esac

    if [[ "$line" = /* ]]; then
      entry="$line"
    else
      entry="$playlist_music_dir/$line"

      if [ ! -f "$entry" ]; then
        entry="$playlist_dir/$line"
      fi
    fi

    if [ ! -f "$entry" ]; then
      echo "Playlist entry not found: $line" >&2
      continue
    fi

    add_track "$entry"
  done < "$playlist"
}

for file in "$@"; do
  case "$file" in
    *.m3u|*.M3U|*.m3u8|*.M3U8)
      add_playlist "$file"
      ;;
    *)
      add_track "$file"
      ;;
  esac
done

if [ "$was_active" -eq 0 ] && [ -n "$first_id" ]; then
  mpd_command "playid $first_id" >/dev/null
fi

