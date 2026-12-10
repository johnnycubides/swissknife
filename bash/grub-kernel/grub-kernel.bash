#!/usr/bin/env bash
set -euo pipefail

BOOT_DIR="${GRUB_BOOT_DIR:-/boot}"
GRUB_DIR="$BOOT_DIR/grub"
GRUB_CFG="$GRUB_DIR/grub.cfg"
DEFAULTS_DIR="${GRUB_DEFAULTS_DIR:-/etc/default/grub.d}"
DEFAULTS_FILE="$DEFAULTS_DIR/99-swissknife-kernel.cfg"
MANAGED_HEADER='# Managed by swissknife grub-kernel.bash'

kernel_entries() {
    local config="${1:-$GRUB_CFG}"
    if [[ ! -r "$config" ]]; then
        printf 'Cannot read %s. If it exists but is restricted, rerun with sudo.\n' "$config" >&2
        return 1
    fi

    # Debian's 10_linux puts the stable, quoted ID just before the opening brace.
    if ! awk '
        /^### BEGIN \/etc\/grub.d\/10_linux ###$/ { in_linux = 1; next }
        /^### END \/etc\/grub.d\/10_linux ###$/ { exit }
        !in_linux { next }

        /^}/ { submenu = "" }
        $1 == "submenu" && $(NF-1) ~ /^\047gnulinux-advanced-.+\047$/ {
            submenu = substr($(NF-1), 2, length($(NF-1)) - 2)
        }
        $1 == "menuentry" && $(NF-1) ~ /^\047gnulinux-.+-advanced-.+\047$/ {
            id = substr($(NF-1), 2, length($(NF-1)) - 2)
            version = id
            sub(/^gnulinux-/, "", version)
            sub(/-advanced-.+$/, "", version)
            path = submenu == "" ? id : submenu ">" id
            printf "%s\t%s\n", version, path
            found = 1
        }
        END { if (!found) exit 1 }
    ' "$config"; then
        printf 'No standard Debian kernel entries found in %s.\n' "$config" >&2
        return 1
    fi
}

list_kernels() {
    local entries version entry running
    entries=$(kernel_entries)
    running=$(uname -r)

    while IFS=$'\t' read -r version entry; do
        if [[ "$version" == "$running" ]]; then
            printf '%s (running)\n' "$version"
        else
            printf '%s\n' "$version"
        fi
    done <<< "$entries"
}

configured_default() {
    awk '
        /^### BEGIN \/etc\/grub.d\/00_header ###$/ { in_header = 1; next }
        /^### END \/etc\/grub.d\/00_header ###$/ { exit }
        in_header && /^[[:blank:]]*set default="[^"]+"[[:blank:]]*$/ {
            sub(/^[[:blank:]]*set default="/, "")
            sub(/"[[:blank:]]*$/, "")
            if ($0 != "${next_entry}") value = $0
        }
        END { if (value == "") exit 1; print value }
    ' "$1"
}

# Index 0 follows the newest Debian kernel only when Debian opens the menu.
debian_is_first() {
    awk '
        /^### BEGIN \/etc\/grub.d\/10_linux ###$/ { in_linux = 1 }
        /^[[:blank:]]*(menuentry|submenu)[[:blank:]]/ {
            ok = in_linux && $1 == "menuentry" &&
                 $(NF-1) ~ /^\047gnulinux-(simple-.+|.+-advanced-.+)\047$/
            exit
        }
        END { if (!ok) exit 1 }
    ' "$1"
}

apply_default() (
    local entry="$1" menu_tmp='' defaults_tmp='' revert=false
    local entries effective candidate allowed='^[a-zA-Z0-9._/+>-]+$'

    if [[ ! "$entry" =~ $allowed ]]; then
        printf 'Unsupported GRUB entry ID: %s\n' "$entry" >&2
        return 1
    fi
    if [[ -L "$GRUB_CFG" || ! -f "$GRUB_CFG" ]]; then
        printf 'Expected an existing GRUB menu file at %s.\n' "$GRUB_CFG" >&2
        return 1
    fi
    if [[ -e "$DEFAULTS_FILE" || -L "$DEFAULTS_FILE" ]]; then
        if [[ -L "$DEFAULTS_FILE" || ! -f "$DEFAULTS_FILE" ]] ||
            [[ "$(head -n 1 -- "$DEFAULTS_FILE")" != "$MANAGED_HEADER" ]]; then
            printf 'Refusing to overwrite an unmanaged file: %s\n' "$DEFAULTS_FILE" >&2
            return 1
        fi
    fi

    cleanup() {
        if [[ "$revert" == true ]]; then
            if [[ -f "$defaults_tmp/previous" ]]; then
                if ! mv -T -- "$defaults_tmp/previous" "$DEFAULTS_FILE"; then
                    printf 'Could not restore %s. Backup kept at %s/previous.\n' \
                        "$DEFAULTS_FILE" "$defaults_tmp" >&2
                    return 1
                fi
            elif ! rm -f -- "$DEFAULTS_FILE"; then
                printf 'Could not remove the unactivated setting at %s.\n' "$DEFAULTS_FILE" >&2
                return 1
            fi
        fi
        if [[ -n "$defaults_tmp" ]]; then rm -rf -- "$defaults_tmp"; fi
        if [[ -n "$menu_tmp" ]]; then rm -rf -- "$menu_tmp"; fi
    }
    trap cleanup EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM

    mkdir -p -- "$DEFAULTS_DIR"
    defaults_tmp=$(mktemp -d -- "$DEFAULTS_DIR/.swissknife-kernel.XXXXXX")
    menu_tmp=$(mktemp -d -- "$GRUB_DIR/.swissknife-kernel.XXXXXX")
    candidate="$menu_tmp/grub.cfg"

    if [[ -f "$DEFAULTS_FILE" ]]; then
        cp -p -- "$DEFAULTS_FILE" "$defaults_tmp/previous"
    fi
    printf "%s\nGRUB_DEFAULT='%s'\n" "$MANAGED_HEADER" "$entry" > "$defaults_tmp/default.cfg"
    revert=true
    mv -T -- "$defaults_tmp/default.cfg" "$DEFAULTS_FILE"

    # Debian's update-grub uses grub-mkconfig. Build and check a candidate first.
    if ! grub-mkconfig -o "$candidate" || ! grub-script-check "$candidate"; then
        printf 'GRUB menu generation failed. The active menu was not changed.\n' >&2
        return 1
    fi
    if ! effective=$(configured_default "$candidate") || [[ "$effective" != "$entry" ]]; then
        printf 'The generated menu did not use the requested default. Check other GRUB settings.\n' >&2
        return 1
    fi

    entries=$(kernel_entries "$candidate")
    if [[ "$entry" == 0 ]]; then
        if ! debian_is_first "$candidate"; then
            printf 'The first generated menu entry is not a normal Debian kernel.\n' >&2
            return 1
        fi
    elif ! cut -f 2 <<< "$entries" | grep -Fx -- "$entry" >/dev/null; then
        printf 'The selected kernel is missing from the generated menu.\n' >&2
        return 1
    fi

    chmod 600 -- "$candidate"
    mv -T -- "$candidate" "$GRUB_CFG"
    revert=false
)

select_kernel() {
    local version="$1" entries entry
    entries=$(kernel_entries)
    entry=$(awk -F '\t' -v version="$version" '$1 == version { print $2 }' <<< "$entries")
    if [[ -z "$entry" || "$entry" == *$'\n'* ]]; then
        printf 'Kernel version not found or ambiguous: %s. Run list for available versions.\n' "$version" >&2
        return 1
    fi
    apply_default "$entry"
    printf 'GRUB now defaults to Linux %s. The system has not restarted.\n' "$version"
}

select_latest() {
    apply_default 0
    printf 'GRUB now defaults to the latest Debian kernel. The system has not restarted.\n'
}

show_status() {
    local entries effective version
    entries=$(kernel_entries)
    if ! effective=$(configured_default "$GRUB_CFG"); then
        printf 'Cannot identify the configured GRUB default.\n' >&2
        return 1
    fi
    version=$(awk -F '\t' -v entry="$effective" '$2 == entry { print $1 }' <<< "$entries")
    if [[ "$effective" == 0 ]] && debian_is_first "$GRUB_CFG"; then
        printf 'GRUB default: latest Debian kernel (%s in the current menu).\n' "${entries%%$'\t'*}"
    elif [[ -n "$version" ]]; then
        printf 'GRUB default: fixed kernel %s.\n' "$version"
    else
        printf 'GRUB default: %s (not a recognized Debian kernel selection).\n' "$effective"
    fi
}

help() {
    printf 'Usage: %s [list|select VERSION|latest|status|help]\n' "${0##*/}"
    printf '%s\n' '  list            Show normal Debian kernel entries.' \
        '  select VERSION  Use this exact kernel version on every boot until changed.' \
        '  latest          Always default to the newest installed Debian kernel.' \
        '  status          Show the persistent GRUB default.' \
        '  help          Show this help (default when no command is given).'
}

command="${1:-help}"
if [[ "$command" != select && $# -gt 1 ]]; then
    help >&2
    exit 1
fi

case "$command" in
    list) list_kernels ;;
    select)
        if [[ $# != 2 || -z "$2" ]]; then
            help >&2
            exit 1
        fi
        select_kernel "$2"
        ;;
    latest) select_latest ;;
    status) show_status ;;
    help|-h|--help) help ;;
    *) help >&2; exit 1 ;;
esac
