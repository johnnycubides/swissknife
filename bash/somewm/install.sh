#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
CONFIG_FILE="$SCRIPT_DIR/rc.lua"

VERSION="1.4.7"
SOURCE_URL="https://github.com/trip-zip/somewm.git"
SOURCE_COMMIT="fe4b52fe60459a1db96cb411fc0e2703e7c38c4e"
PREFIX="${SOMEWM_PREFIX:-$HOME/.local/opt/somewm-$VERSION}"
SOMEWM_BIN="$PREFIX/bin/somewm"

BUILD_PACKAGES=(
    build-essential git ca-certificates meson ninja-build pkg-config
    lua5.3 liblua5.3-dev lua-lgi
    libwlroots-0.20-dev libwayland-dev libwayland-bin wayland-protocols
    libdrm-dev libxkbcommon-dev libinput-dev libpixman-1-dev libgbm-dev
    libdbus-1-dev libglib2.0-dev libcairo2-dev libpango1.0-dev
    libgdk-pixbuf-2.0-dev libffi-dev
    libxcb1-dev libxcb-icccm4-dev libxcb-shape0-dev libxcb-util-dev
)
DESKTOP_PACKAGES=(
    gir1.2-glib-2.0 gir1.2-freedesktop gir1.2-pango-1.0
    gir1.2-gdkpixbuf-2.0 gir1.2-rsvg-2.0
    dbus-daemon xwayland lxterminal xfce4-terminal xdg-utils brightnessctl wireplumber
    grim slurp wl-clipboard swayidle swaylock wdisplays
)

dependencies() {
    sudo apt-get --no-remove install "${BUILD_PACKAGES[@]}" "${DESKTOP_PACKAGES[@]}"
}

build() (
    if [[ -x "$SOMEWM_BIN" ]]; then
        printf 'SomeWM is already installed at %s\n' "$SOMEWM_BIN"
        return
    fi
    if [[ -e "$PREFIX" || -L "$PREFIX" ]]; then
        printf 'Install path already exists: %s. Choose a clean path with SOMEWM_PREFIX.\n' "$PREFIX" >&2
        return 1
    fi

    WORK_DIR="$(mktemp -d)"
    trap 'rm -rf -- "$WORK_DIR"' EXIT

    git -c advice.detachedHead=false clone --depth 1 --branch "v$VERSION" -- "$SOURCE_URL" "$WORK_DIR/source"
    if [[ "$(git -C "$WORK_DIR/source" rev-parse HEAD)" != "$SOURCE_COMMIT" ]]; then
        printf 'SomeWM tag does not match the expected commit. Build stopped.\n' >&2
        return 1
    fi

    meson setup "$WORK_DIR/build" "$WORK_DIR/source" \
        --prefix="$PREFIX" --buildtype=release --wrap-mode=nofallback \
        -Dlua_pkg=lua5.3 -Dwlroots_version=0.20 -Dxwayland=enabled \
        -Dsystemd=disabled -Dpam=disabled
    meson compile -C "$WORK_DIR/build"
    meson install -C "$WORK_DIR/build" --no-rebuild
    printf 'Installed SomeWM at %s\n' "$SOMEWM_BIN"
)

check() {
    if [[ ! -x "$SOMEWM_BIN" ]]; then
        printf 'SomeWM is not installed at %s. Run %s build first.\n' "$SOMEWM_BIN" "${0##*/}" >&2
        return 1
    fi

    "$SOMEWM_BIN" --check "$CONFIG_FILE"
}

nested() {
    if [[ ! -x "$SOMEWM_BIN" ]]; then
        printf 'SomeWM is not installed at %s. Run %s build first.\n' "$SOMEWM_BIN" "${0##*/}" >&2
        return 1
    fi
    if [[ ${XDG_SESSION_TYPE:-} != wayland || -z ${WAYLAND_DISPLAY:-} ]]; then
        printf 'Open a terminal in your GNOME Wayland session to run the nested test.\n' >&2
        return 1
    fi

    exec dbus-run-session -- env -u DISPLAY \
        XDG_CURRENT_DESKTOP=somewm SOMEWM_SESSION=nested WLR_BACKENDS=wayland WLR_WL_OUTPUTS=1 \
        "$SOMEWM_BIN" -c "$CONFIG_FILE"
}

native() {
    if [[ ! -x "$SOMEWM_BIN" ]]; then
        printf 'SomeWM is not installed at %s. Run %s build first.\n' "$SOMEWM_BIN" "${0##*/}" >&2
        return 1
    fi
    if [[ ! -t 0 || ${XDG_SESSION_TYPE:-} != tty || -z ${XDG_SESSION_ID:-} || -n ${DISPLAY:-} || -n ${WAYLAND_DISPLAY:-} ]]; then
        printf 'Log in from a local text console to start a native SomeWM session.\n' >&2
        return 1
    fi
    if ! command -v swayidle >/dev/null || ! command -v swaylock >/dev/null; then
        printf 'Install swayidle and swaylock with %s dependencies before starting the native session.\n' "${0##*/}" >&2
        return 1
    fi

    exec dbus-run-session -- env -u WLR_BACKENDS -u WLR_WL_OUTPUTS \
        XDG_CURRENT_DESKTOP=somewm XDG_SESSION_TYPE=wayland SOMEWM_SESSION=native \
        "$SOMEWM_BIN" -c "$CONFIG_FILE"
}

help() {
    printf 'Usage: %s [dependencies|build|check|nested|native|help]\n' "${0##*/}"
    printf '  dependencies  Install build and runtime packages with APT (uses sudo).\n'
    printf '  build         Build SomeWM %s and install it under %s.\n' "$VERSION" "$PREFIX"
    printf '  check         Run the SomeWM configuration checker.\n'
    printf '  nested        Launch in a window from an existing GNOME Wayland session.\n'
    printf '  native        Launch a full Wayland session from a local text console.\n'
    printf 'Configuration: %s\n' "$CONFIG_FILE"
}

case "${1:-help}" in
    dependencies) dependencies ;;
    build) build ;;
    check) check ;;
    nested) nested ;;
    native) native ;;
    help|-h|--help) help ;;
    *) help >&2; exit 1 ;;
esac
