#!/bin/bash

WORK_ENV="${WORK_ENV:-$HOME/gitPackages/venv/work}"

if [ ! -f "$WORK_ENV/bin/activate" ]; then
  echo "Error: Python environment not found at $WORK_ENV. Run install-work-tools.bash all first." >&2
  exit 1
fi

source "$WORK_ENV/bin/activate" || exit 1
trap 'deactivate' EXIT

# Option 1
# yt-dlp --extract-audio --audio-format opus $1

# Option 2
yt-dlp \
  --remote-components ejs:github \
  --js-runtimes node \
  --extractor-args "youtube:player_client=android" \
  --extract-audio --audio-format opus \
  "$1"
# --cookies-from-browser firefox \

# Option 3
# # Exactly
# yt-dlp \
#   --remote-components ejs:github \
#   --js-runtimes node:/home/johnny/.nvm/versions/node/v24.16.0/bin/node \
#   --cookies-from-browser firefox \
#   -f "bestvideo+bestaudio" \
#   -v \
#   "https://www.youtube.com/watch?v=ZOOCtEpGZG0"
