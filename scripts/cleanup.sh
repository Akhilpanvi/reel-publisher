#!/usr/bin/env bash
# reel-publisher · cleanup.sh (MIT)
# After a reel is live: delete the named local video(s) and the "-post.mp4" copies made by upload.sh.
# Usage: cleanup.sh <video.mp4> [more.mp4 ...]
set -euo pipefail
[[ $# -eq 0 ]] && { echo "usage: cleanup.sh <video.mp4> [more ...]" >&2; exit 1; }
freed=0
for f in "$@"; do
  for g in "$f" "${f%.*}-post.mp4"; do
    if [[ -f "$g" ]]; then
      s=$(wc -c <"$g"); freed=$((freed + s)); rm -f "$g"; echo "deleted: $g"
    fi
  done
done
echo "freed: $((freed / 1048576)) MB"
