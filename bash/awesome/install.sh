#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
SOURCE_RC="$SCRIPT_DIR/rc.lua"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/awesome"
TARGET_RC="$CONFIG_DIR/rc.lua"
LOCKER_CONFIG="$CONFIG_DIR/screen-locker"
POWER_POLICY="$SCRIPT_DIR/logind-power-button.conf"
POWER_POLICY_TARGET="/etc/systemd/logind.conf.d/60-awesome-power-button.conf"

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

install_brightnessctl() {
    if command -v brightnessctl >/dev/null; then
        printf 'brightnessctl is already installed.\n'
        return
    fi

    if ! command -v apt-get >/dev/null; then
        printf 'Install brightnessctl with your package manager, then run this script again.\n' >&2
        return 1
    fi

    sudo apt-get install brightnessctl
}

install_wpctl() {
    if command -v wpctl >/dev/null; then
        printf 'wpctl is already installed.\n'
        return
    fi

    if ! command -v apt-get >/dev/null; then
        printf 'Install WirePlumber to get wpctl with your package manager.\n' >&2
        return 1
    fi

    sudo apt-get --no-remove install wireplumber
}

install_xinput() {
    if command -v xinput >/dev/null; then
        printf 'xinput is already installed.\n'
        return
    fi

    if ! command -v apt-get >/dev/null; then
        printf 'Install xinput with your package manager, then run this script again.\n' >&2
        return 1
    fi

    sudo apt-get install xinput
}

install_xrandr() {
    if command -v xrandr >/dev/null; then
        printf 'xrandr is already installed.\n'
        return
    fi

    if ! command -v apt-get >/dev/null; then
        printf 'Install xrandr with your package manager, then run this script again.\n' >&2
        return 1
    fi

    sudo apt-get install x11-xserver-utils
}

install_arandr() {
    if command -v arandr >/dev/null; then
        printf 'ARandR is already installed.\n'
        return
    fi

    if ! command -v apt-get >/dev/null; then
        printf 'Install ARandR with your package manager, then run this script again.\n' >&2
        return 1
    fi

    sudo apt-get install arandr
}

install_screenshot_tools() {
    local package
    local missing=()

    for package in scrot xclip; do
        if ! command -v "$package" >/dev/null; then
            missing+=("$package")
        fi
    done

    if [[ ${#missing[@]} -eq 0 ]]; then
        printf 'scrot and xclip are already installed.\n'
        return
    fi

    if ! command -v apt-get >/dev/null; then
        printf 'Install the missing screenshot tools with your package manager: %s\n' "${missing[*]}" >&2
        return 1
    fi

    sudo apt-get install "${missing[@]}"
}

install_screen_lock() {
    if command -v xss-lock >/dev/null && command -v xsecurelock >/dev/null; then
        printf 'xss-lock and xsecurelock are already installed.\n'
        return
    fi

    if ! command -v apt-get >/dev/null; then
        printf 'Install xss-lock and xsecurelock with your package manager.\n' >&2
        return 1
    fi

    sudo apt-get --no-remove install xss-lock xsecurelock
}

configure_power_button() {
    if ! systemd-inhibit --list --no-legend --no-pager | awk -v uid="$UID" '
        ($1 == "xss-lock" || $1 == "xfce4-screensaver") && $2 == uid && $5 == "sleep" && $NF == "delay" { ready = 1 }
        END { exit !ready }
    '; then
        printf 'Start the Awesome screen locker before applying the power button policy.\n' >&2
        return 1
    fi

    if [[ -L "$POWER_POLICY_TARGET" ]]; then
        printf 'Power button policy is a symlink at %s. It was not changed.\n' "$POWER_POLICY_TARGET" >&2
        return 1
    fi
    if [[ -e "$POWER_POLICY_TARGET" ]]; then
        if ! cmp -s -- "$POWER_POLICY" "$POWER_POLICY_TARGET"; then
            printf 'A different power button policy exists at %s. It was not changed.\n' "$POWER_POLICY_TARGET" >&2
            return 1
        fi
    else
        sudo install -D -m 0644 -- "$POWER_POLICY" "$POWER_POLICY_TARGET"
    fi

    sudo systemctl reload systemd-logind.service
    local action
    action=$(busctl --system get-property org.freedesktop.login1 /org/freedesktop/login1 \
        org.freedesktop.login1.Manager HandlePowerKey)
    if [[ "$action" != 's "suspend"' ]]; then
        printf 'Unexpected power button action: %s\n' "$action" >&2
        return 1
    fi
    printf 'Power button action: suspend. Physical testing is still required.\n'
}

configure_touch_unlock() {
    if ! command -v xfce4-screensaver >/dev/null || ! command -v xfconf-query >/dev/null || ! command -v onboard >/dev/null; then
        printf 'Install xfce4-screensaver and onboard using APT, then run this command again.\n' >&2
        return 1
    fi
    if [[ -L "$LOCKER_CONFIG" || ( -e "$LOCKER_CONFIG" && ! -f "$LOCKER_CONFIG" ) ]]; then
        printf 'Unexpected locker configuration path: %s\n' "$LOCKER_CONFIG" >&2
        return 1
    fi

    local channel=xfce4-screensaver
    local setting
    for setting in /saver/enabled /saver/idle-activation/enabled /lock/enabled /lock/saver-activation/enabled \
        /lock/sleep-activation /lock/embedded-keyboard/enabled /lock/embedded-keyboard/displayed; do
        xfconf-query -c "$channel" -p "$setting" -n -t bool -s true
    done
    xfconf-query -c "$channel" -p /saver/mode -n -t int -s 0
    xfconf-query -c "$channel" -p /saver/idle-activation/delay -n -t int -s 5
    xfconf-query -c "$channel" -p /lock/saver-activation/delay -n -t int -s 0
    xfconf-query -c "$channel" -p /lock/embedded-keyboard/command -n -t string -s 'onboard -e'

    mkdir -p -- "$CONFIG_DIR"
    printf 'xfce\n' > "$LOCKER_CONFIG"
    printf 'Touch unlock is configured. Sign out of Awesome and sign back in to switch lockers.\n'
}

install_idle_suspend() {
    if command -v xprintidle >/dev/null; then
        printf 'xprintidle is already installed.\n'
        return
    fi

    if ! command -v apt-get >/dev/null; then
        printf 'Install xprintidle with your package manager.\n' >&2
        return 1
    fi

    sudo apt-get --no-remove install xprintidle
}

all() {
    install_brightnessctl
    install_wpctl
    install_xinput
    install_xrandr
    install_arandr
    install_screenshot_tools
    install_screen_lock
    install_idle_suspend
    install
}

help() {
    printf 'Usage: %s [all|install|brightnessctl|screen-lock|touch-unlock|power-button|idle-suspend|help]\n' "${0##*/}"
    printf '  all           Install Awesome dependencies and link the configuration.\n'
    printf '  install       Link the configuration without overwriting existing files (default).\n'
    printf '  brightnessctl Install only the brightness control tool using APT.\n'
    printf '  screen-lock   Install xss-lock and xsecurelock using APT.\n'
    printf '  touch-unlock  Configure XFCE Screensaver with Onboard for the next Awesome login.\n'
    printf '  power-button  Set the system power button action to suspend after the locker starts.\n'
    printf '  idle-suspend  Install xprintidle for automatic suspend.\n'
    printf 'Configuration path: %s\n' "$TARGET_RC"
}

case "${1:-install}" in
    all) all ;;
    install) install ;;
    brightnessctl) install_brightnessctl ;;
    screen-lock) install_screen_lock ;;
    touch-unlock) configure_touch_unlock ;;
    power-button) configure_power_button ;;
    idle-suspend) install_idle_suspend ;;
    help|-h|--help) help ;;
    *) help >&2; exit 1 ;;
esac
