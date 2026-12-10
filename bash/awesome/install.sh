#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
SOURCE_RC="$SCRIPT_DIR/rc.lua"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/awesome"
TARGET_RC="$CONFIG_DIR/rc.lua"

install() {
    if [[ ! -f "$SOURCE_RC" ]]; then
        printf 'Source configuration not found: %s\n' "$SOURCE_RC" >&2
        return 1
    fi

    if [[ -L "$TARGET_RC" && "$(readlink -f -- "$TARGET_RC")" == "$SOURCE_RC" ]]; then
        printf 'Configuration already linked: %s\n' "$TARGET_RC"
        return
    fi

    if [[ -e "$TARGET_RC" || -L "$TARGET_RC" ]]; then
        printf 'Configuration already exists at %s. Move it to a backup path and try again.\n' "$TARGET_RC" >&2
        return 1
    fi

    mkdir -p -- "$CONFIG_DIR"
    ln -srT -- "$SOURCE_RC" "$TARGET_RC"
    printf 'Linked %s to %s\n' "$TARGET_RC" "$SOURCE_RC"
}

help() {
    printf 'Usage: %s [install|help]\n' "${0##*/}"
    printf 'Link the repository configuration at %s without overwriting an existing file or link.\n' "$TARGET_RC"
}

case "${1:-install}" in
    install) install ;;
    help|-h|--help) help ;;
    *) help >&2; exit 1 ;;
esac
