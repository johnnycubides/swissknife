#!/usr/bin/env bash
set -euo pipefail

SESSION_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/somewm/swissknife-gdm"

if [[ ${GDMSESSION:-} != swissknife-somewm || ${XDG_SESSION_TYPE:-} != wayland \
    || -z ${XDG_SESSION_ID:-} || -z ${XDG_RUNTIME_DIR:-} ]]; then
    printf 'Select SomeWM (Wayland) from the GDM login screen.\n' >&2
    exit 1
fi

if [[ ! -x "$SESSION_CONFIG/somewm" || ! -r "$SESSION_CONFIG/rc.lua" ]]; then
    printf 'SomeWM is not configured for this account. Run install.sh register-session from its checkout.\n' >&2
    exit 1
fi
if ! command -v swayidle >/dev/null || ! command -v swaylock >/dev/null; then
    printf 'SomeWM requires swayidle and swaylock. Run install.sh dependencies.\n' >&2
    exit 1
fi

# Keep the session and D-Bus environment provided by GDM, not a nested display.
SOMEWM_BIN="$(readlink -e -- "$SESSION_CONFIG/somewm")"
exec env -u DISPLAY -u WAYLAND_DISPLAY -u WAYLAND_SOCKET -u WLR_BACKENDS -u WLR_WL_OUTPUTS \
    XDG_CURRENT_DESKTOP=somewm SOMEWM_SESSION=native \
    "$SOMEWM_BIN" -c "$SESSION_CONFIG/rc.lua"
