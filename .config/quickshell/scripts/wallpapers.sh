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

        # Do not persist a wallpaper the compositor rejected. The exit status
        # catches a missing daemon or a bad path; listactive confirms the
        # monitor is actually showing the requested image.
        if ! hyprctl hyprpaper wallpaper "$mon, $path, $fit" >/dev/null 2>&1; then
            exit 1
        fi
        wanted=$(readlink -f -- "$path" 2>/dev/null || printf '%s' "$path")
        applied=""
        for _ in 1 2 3; do
            applied=$(hyprctl hyprpaper listactive 2>/dev/null \
                      | awk -F': ' -v m="$mon" '$1 == m { print $2; exit }')
            [ "$applied" = "$path" ] && break
            [ -n "$applied" ] \
                && [ "$(readlink -f -- "$applied" 2>/dev/null)" = "$wanted" ] \
                && break
            sleep 0.1
        done
        if [ "$applied" != "$path" ] \
                && [ "$(readlink -f -- "$applied" 2>/dev/null)" != "$wanted" ]; then
            exit 1
        fi

        if [ ! -f "$CONF" ]; then
            printf 'splash = false\nipc = true\n' > "$CONF"
        fi

        # Drop the previous block for this monitor. An awk comparison keeps a
        # monitor name literal; interpolating it into sed would treat dots and
        # brackets as regex syntax.
        tmp=$(mktemp) || exit 1
        if ! awk -v mon="$mon" '
            /^wallpaper[[:space:]]*\{/ {
                in_block = 1; drop = 0; block = $0 ORS; next
            }
            in_block {
                block = block $0 ORS
                if ($0 ~ /^[[:space:]]*monitor[[:space:]]*=/) {
                    value = $0
                    sub(/^[^=]*=[[:space:]]*/, "", value)
                    sub(/[[:space:]]+$/, "", value)
                    if (value == mon) drop = 1
                }
                if ($0 ~ /^\}/) {
                    if (!drop) printf "%s", block
                    in_block = 0
                }
                next
            }
            { print }
        ' "$CONF" > "$tmp"; then
            rm -f "$tmp"
            exit 1
        fi
        mv "$tmp" "$CONF" || { rm -f "$tmp"; exit 1; }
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
