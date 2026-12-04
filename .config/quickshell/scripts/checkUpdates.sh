#!/usr/bin/env bash

# Sourced from: https://github.com/Jas-SinghFSU/HyprPanel

has_param() {
    local term="$1"
    shift
    for arg in "$@"; do
        [[ "$arg" == "$term" ]] && return 0
    done
    return 1
}

wait_for_process_to_finish() {
    local process_name="$1"
    local attempts=0
    while pgrep -x "$process_name" >/dev/null && (( attempts < 30 )); do
        sleep 1
        ((attempts++))
    done
}

check_arch_updates() {
    local aur_helper=""
    if command -v paru &>/dev/null; then
        aur_helper="paru"
    elif command -v yay &>/dev/null; then
        aur_helper="yay"
    fi

    local official_list=""
    local aur_list=""

    if has_param "-tooltip" "$@"; then
        wait_for_process_to_finish "checkupdates"
    fi

    if ! has_param "-y" "$@"; then
        official_list=$(checkupdates 2>/dev/null)
    fi

    if ! has_param "-p" "$@" && [[ -n "$aur_helper" ]]; then
        aur_list=$("$aur_helper" -Qum 2>/dev/null)
    fi

    if has_param "-tooltip" "$@"; then
        if [[ -n "$official_list" ]]; then
            echo "pacman:"
            echo "$official_list" | head -n 50
        fi
        if [[ -n "$official_list" && -n "$aur_list" ]]; then
            echo ""
        fi
        if [[ -n "$aur_list" ]]; then
            echo "AUR:"
            echo "$aur_list" | head -n 50
        fi
    else
        local official_count=0
        local aur_count=0
        [[ -n "$official_list" ]] && official_count=$(printf '%s\n' "$official_list" | wc -l)
        [[ -n "$aur_list" ]] && aur_count=$(printf '%s\n' "$aur_list" | wc -l)
        echo $((official_count + aur_count))
    fi
}

check_ubuntu_updates() {
    apt-get -s -o Debug::NoLocking=true upgrade 2>/dev/null | grep -c '^Inst'
}

check_fedora_updates() {
    dnf check-update -q 2>/dev/null | awk 'NF >= 3 && $1 !~ /^(Loaded|Last|Obsoleting)/ { count++ } END { print count+0 }'
}

case "$1" in
    -arch)   check_arch_updates "$2" "$3" ;;
    -ubuntu) check_ubuntu_updates ;;
    -fedora) check_fedora_updates ;;
    *)       echo "0" ;;
esac