#!/bin/bash
set -euo pipefail

WORK_ENV="${WORK_ENV:-$HOME/gitPackages/venv/work}"
PYTHON="/usr/bin/python3"
DENO_PREFIX="$HOME/.local"

dependencies() {
  sudo apt update
  sudo apt install -y ffmpeg python3 python3-venv

  # Reuse Node.js and npm when already available, including through nvm.
  if ! command -v node >/dev/null 2>&1 || ! command -v npm >/dev/null 2>&1; then
    sudo apt install -y nodejs npm
  fi
}

deno() {
  # Keep the README's npm installation, without requiring global sudo access.
  npm install --global --prefix "$DENO_PREFIX" deno
  echo "Deno installed in $DENO_PREFIX/bin. Add this directory to PATH if needed."
}

work_env() {
  if [ ! -e "$WORK_ENV" ]; then
    echo "Creating Python environment: $WORK_ENV"
    mkdir -p "$(dirname "$WORK_ENV")"
    "$PYTHON" -m venv "$WORK_ENV"
  elif [ ! -f "$WORK_ENV/pyvenv.cfg" ] || [ ! -x "$WORK_ENV/bin/python" ]; then
    echo "Error: $WORK_ENV exists but is not a valid Python environment." >&2
    return 1
  else
    echo "Using existing Python environment: $WORK_ENV"
  fi
}

install() {
  work_env
  "$WORK_ENV/bin/python" -m pip install --upgrade yt-dlp spotdl
}

all() {
  dependencies
  deno
  install
}

help() {
  cat <<'EOF'
Usage: bash install-work-tools.bash [all|dependencies|deno|install|help]

  all           Install external dependencies, Deno and Python tools.
  dependencies  Install ffmpeg and Python/venv with apt; install Node.js/npm if missing.
  deno          Install Deno with npm under $HOME/.local (requires Node.js/npm).
  install       Create or reuse work and install yt-dlp and spotdl with pip.
  help          Show this help.

Default environment: $HOME/gitPackages/venv/work
Override it with the WORK_ENV environment variable.
New environments use /usr/bin/python3, without activating Conda.
Run as your regular user; only apt commands use sudo.
Node.js/npm already available through nvm are reused.
Command symlinks are not installed by this script.
EOF
}

case "${1:-help}" in
  all) all ;;
  dependencies) dependencies ;;
  deno) deno ;;
  install) install ;;
  help|-h|--help) help ;;
  *) help >&2; exit 1 ;;
esac
