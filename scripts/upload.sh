#!/usr/bin/env bash
# reel-publisher · upload.sh (MIT)
# Make a post-ready copy of a video (H.264/AAC, faststart) and upload it to a public Vercel Blob store.
# Prints the public MP4 URL on the last line.
# Usage: upload.sh <video.mp4> [publish-folder]
#   publish-folder: the folder linked with `vercel link` that holds .env.local (default: $REEL_PUBLISH_DIR or cwd)
set -euo pipefail

src="${1:-}"
[[ -z "$src" ]] && { echo "usage: upload.sh <video.mp4> [publish-folder]" >&2; exit 1; }
[[ -f "$src" ]] || { echo "not found: $src" >&2; exit 1; }
src="$(cd "$(dirname "$src")" && pwd)/$(basename "$src")"   # absolute: the upload runs from the publish folder
pub="${2:-${REEL_PUBLISH_DIR:-$PWD}}"
[[ -f "$pub/.env.local" ]] || { echo "no .env.local in $pub (run: vercel env pull .env.local --yes)" >&2; exit 1; }
command -v ffmpeg >/dev/null || { echo "ffmpeg is not installed" >&2; exit 1; }
command -v vercel >/dev/null || { echo "vercel CLI is not installed (npm i -g vercel)" >&2; exit 1; }

base="$(basename "${src%.*}")"
slug="$(printf '%s' "$base" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9' '-' | sed 's/^-//;s/-$//')"
out="${src%.*}-post.mp4"

ffmpeg -y -loglevel error -i "$src" -c:v libx264 -preset slow -crf 22 -pix_fmt yuv420p \
  -c:a aac -b:a 160k -movflags +faststart "$out"

set -a; source "$pub/.env.local"; set +a
url="$(cd "$pub" && vercel blob put "$out" --pathname "reels/${slug:-reel}-$(date +%Y%m%d-%H%M%S).mp4" </dev/null 2>&1 \
  | grep -Eo 'https://[^ ]+\.mp4' | tail -1)"
[[ -n "$url" ]] || { echo "upload failed" >&2; exit 1; }
echo "$url"
