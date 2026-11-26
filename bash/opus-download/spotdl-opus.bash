#!/bin/bash

WORK_ENV="${WORK_ENV:-$HOME/gitPackages/venv/work}"

if [ ! -f "$WORK_ENV/bin/activate" ]; then
  echo "Error: Python environment not found at $WORK_ENV. Run install-work-tools.bash all first." >&2
  exit 1
fi

source "$WORK_ENV/bin/activate" || exit 1
trap 'deactivate' EXIT

spotdl \
  download \
  "$1" \
  --format opus \
  --yt-dlp-args \
  "--remote-components ejs:github --js-runtimes node --extractor-args youtube:player_client=android"
