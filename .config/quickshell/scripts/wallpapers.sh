#!/usr/bin/env bash

#   wallpapers.sh list                  one wallpaper path per line
#   wallpapers.sh active                "monitor|path" for each monitor
#   wallpapers.sh current <monitor>     configured path for a monitor
#   wallpapers.sh fit <monitor>         configured fit mode for a monitor
#   wallpapers.sh set <mon> <path> <fit> apply with hyprpaper + save config

set -u

WALLDIR=${WALLDIR:-$HOME/.config/hypr/images/wallpapers}
CONF=${HYPRPAPER_CONF:-$HOME/.config/hypr/hyprpaper.conf}

get_conf_val() {
    local mon=$1
    local key=$2
    [ -f "$CONF" ] || return
    awk -v mon="$mon" -v key="$key" '
        /^wallpaper[[:space:]]*\{/ { in_block=1; match_mon=0; val="" }
        in_block && $0 ~ "monitor[[:space:]]*=[[:space:]]*" mon "([[:space:]]|$)" { match_mon=1 }
        in_block && $0 ~ key "[[:space:]]*=" {
            sub(/^[^=]*=[[:space:]]*/, "", $0)
            gsub(/[[:space:]]+$/, "", $0)
            val=$0
        }
        in_block && /^\}/ {
            if (match_mon && val != "") { print val; exit }
            in_block=0
        }
    ' "$CONF"
}

case "${1:-list}" in
    list)
        [ -d "$WALLDIR" ] || exit 0
        find "$WALLDIR" -maxdepth 1 -type f \
            \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' \
               -o -iname '*.webp' -o -iname '*.gif' \) \
            -print | sort
        ;;
    active)
        # What each monitor is showing right now, for the Matugen picker. The
        # compositor is the authority; the config is the fallback.
        while read -r mon; do
            [ -n "$mon" ] || continue
            path=$(hyprctl hyprpaper listactive 2>/dev/null \
                   | awk -F': ' -v m="$mon" '$1 == m { print $2; exit }')
            [ -n "$path" ] || path=$(get_conf_val "$mon" "path")
            path=${path/#\~/$HOME}
            [ -n "$path" ] && printf '%s|%s\n' "$mon" "$path"
        done < <(hyprctl monitors 2>/dev/null | awk '/^Monitor / { print $2 }')
        ;;
    current)
        mon=${2:-}
        [ -n "$mon" ] && get_conf_val "$mon" "path"
        ;;
    fit)
        mon=${2:-}
        [ -n "$mon" ] && get_conf_val "$mon" "fit_mode"
        ;;
    set)
        mon=${2:-}
        path=${3:-}
        fit=${4:-cover}
        [ -n "$mon" ] && [ -n "$path" ] || exit 1
        [ -f "$path" ] || exit 1
        case "$fit" in
            cover|contain|fill|tile) ;;
            *) fit=cover ;;
        esac

        hyprctl hyprpaper wallpaper "$mon, $path, $fit" >/dev/null 2>&1

        if [ ! -f "$CONF" ]; then
            printf 'splash = false\nipc = true\n' > "$CONF"
        fi

        sed -i "/wallpaper {/,/}/ { /monitor = $mon/ { d; }; /wallpaper {/ { :a; N; /}/! ba; /monitor = $mon/d; } }" "$CONF"
        sed -i '/^$/N; /^\n$/D' "$CONF"
        sed -i -e :a -e '/^\n*$/{$d;N;ba' -e '}' "$CONF"
        {
            printf '\nwallpaper {\n'
            printf '    monitor = %s\n' "$mon"
            printf '    path = %s\n' "$path"
            printf '    fit_mode = %s\n' "$fit"
            printf '}\n'
        } >> "$CONF"
        ;;
    *)
        echo "usage: wallpapers.sh list|current <monitor>|set <monitor> <path> <fit>" >&2
        exit 2
        ;;
esac
