#!/bin/bash
# --------------------------------------------------
# MP3 Rebuild Script with full tag copy (metadata & album art)
# Works with files or folders (multiple)
# --------------------------------------------------

if [ $# -lt 1 ]; then
  echo "Usage: $0 <file_or_folder> [more...]"
  exit 1
fi

# Check dependency
command -v ffmpeg >/dev/null 2>&1 || { echo "ffmpeg not found. Install with sudo apt install ffmpeg"; exit 1; }

process_mp3() {
  local file="$1"
  local dir="$(dirname "$file")"
  local base="$(basename "$file" .mp3)"
  local wavfile="$dir/${base}.wav"
  local newmp3="$dir/${base}_new.mp3"

  echo "🎵 Processing: $base.mp3"

  # Decode to WAV
  ffmpeg -y -loglevel error -i "$file" "$wavfile"

  # Re-encode back to MP3 with full metadata and album art
  ffmpeg -y -loglevel error -i "$file" -map_metadata 0 -q:a 0 "$newmp3"

  # Replace original
  mv -f "$newmp3" "$file"
  rm -f "$wavfile"

  echo "  ✅ Done: $base.mp3"
  echo "-----------------------------------------------"
}

# Loop over all targets
for TARGET in "$@"; do
  if [ -f "$TARGET" ] && [[ "$TARGET" == *.mp3 ]]; then
    process_mp3 "$TARGET"
  elif [ -d "$TARGET" ]; then
    shopt -s nullglob
    for f in "$TARGET"/*.mp3; do process_mp3 "$f"; done
    echo "✅ Folder done: $TARGET"
  else
    echo "❌ Skipping: $TARGET (not MP3 or folder)"
  fi
done

echo "✅ All targets complete."

