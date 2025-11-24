#!/bin/bash
# --------------------------------------------------
# FLAC Metadata + Album Art Rebuilder (multi-target)
# Usage:
#   ./flac_rebuild.sh <file_or_folder> [more...]
# --------------------------------------------------

if [ $# -lt 1 ]; then
  echo "Usage: $0 <file_or_folder> [more...]"
  exit 1
fi

for cmd in flac metaflac; do
  if ! command -v "$cmd" &>/dev/null; then
    echo "❌ $cmd not found. Install with: sudo apt install flac"
    exit 1
  fi
done

process_flac() {
  local file="$1"
  local dir="$(dirname "$file")"
  local base="$(basename "$file" .flac)"
  local tagtxt="$dir/${base}.tags.txt"
  local picfile="$dir/${base}.cover.jpg"
  local wavfile="$dir/${base}.wav"
  local newflac="$dir/${base}_new.flac"

  echo "🎵 Processing: $base.flac"

  # Export tags and cover
  metaflac --export-tags-to="$tagtxt" "$file"
  metaflac --export-picture-to="$picfile" "$file" 2>/dev/null

  # Decode and re-encode
  ffmpeg -err_detect ignore_err -i "$file" -c:a pcm_s16le "$wavfile" >/dev/null 2>&1 || { echo "  ❌ Decode failed"; rm -f "$tagtxt" "$picfile"; return; }
  flac --best -f -o "$newflac" "$wavfile" >/dev/null 2>&1 || { echo "  ❌ Re-encode failed"; rm -f "$wavfile" "$tagtxt" "$picfile"; return; }

  # Re-apply tags + picture
  metaflac --remove-all-tags "$newflac"
  metaflac --import-tags-from="$tagtxt" "$newflac"
  [ -f "$picfile" ] && metaflac --import-picture-from="$picfile" "$newflac"

  mv -f "$newflac" "$file"
  rm -f "$tagtxt" "$wavfile" "$picfile"
  echo "  ✅ Done: $base.flac"
  echo "-----------------------------------------------"
}

for TARGET in "$@"; do
  if [ -f "$TARGET" ] && [[ "$TARGET" == *.flac ]]; then
    process_flac "$TARGET"
  elif [ -d "$TARGET" ]; then
    shopt -s nullglob
    files=("$TARGET"/*.flac)
    if [ ${#files[@]} -eq 0 ]; then
      echo "⚠️  No FLACs in $TARGET"
    else
      for f in "${files[@]}"; do process_flac "$f"; done
      echo "✅ Folder done: $TARGET"
    fi
  else
    echo "❌ Skipping: $TARGET (not a FLAC or folder)"
  fi
done

echo "✅ All targets complete."

