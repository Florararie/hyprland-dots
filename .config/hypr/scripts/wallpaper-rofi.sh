#!/usr/bin/env bash

# Rofi frontend for the Quickshell wallpaper backend. Listing, current values
# and config writing live in ~/.config/quickshell/scripts/wallpapers.sh; this
# script only presents the picker and passes the chosen monitor, path and fit.

set -u

WALLPAPERS=${WALLPAPERS_SCRIPT:-$HOME/.config/quickshell/scripts/wallpapers.sh}
THEME=${WALLPAPER_THEME:-$HOME/.config/hypr/rofi/main.rasi}

[ -x "$WALLPAPERS" ] || {
    rofi -e "Wallpaper backend not found: $WALLPAPERS" -theme "$THEME" >/dev/null 2>&1
    exit 1
}

mapfile -t WALLS < <("$WALLPAPERS" list)
[ "${#WALLS[@]}" -eq 0 ] && exit 1

FOCUSED_MON=$(hyprctl monitors -j | jq -r '.[] | select(.focused == true) | .name')
WALL_ROW=0
if [ -n "$FOCUSED_MON" ]; then
    CURRENT_WALL=$("$WALLPAPERS" current "$FOCUSED_MON")
    CURRENT_BASE=${CURRENT_WALL##*/}
    for i in "${!WALLS[@]}"; do
        if [ "${WALLS[$i]##*/}" == "$CURRENT_BASE" ]; then
            WALL_ROW=$i
            break
        fi
    done
fi

WALL_INDEX=$(
    for wall in "${WALLS[@]}"; do
        clean_name=${wall##*/}
        clean_name=${clean_name%.*}
        printf '%s\0icon\x1f%s\n' "$clean_name" "$wall"
    done | rofi -dmenu -i -show-icons -format 'i' -selected-row "$WALL_ROW" -p "Wallpaper:" \
        -theme "$THEME" \
        -theme-str '
            window { width: 820px; }
            listview {
                columns: 3;
                lines: 2;
                spacing: 12px;
                fixed-columns: true;
            }
            element {
                orientation: vertical;
                padding: 12px;
                spacing: 8px;
                border-radius: 12px;
            }
            element-icon {
                size: 180px;
                horizontal-align: 0.5;
            }
            element-text {
                horizontal-align: 0.5;
            }
            entry { placeholder: "Search wallpapers..."; }
        '
)

[ -z "$WALL_INDEX" ] && exit 0
WALL_PATH="${WALLS[$WALL_INDEX]}"

mapfile -t MONITORS < <(hyprctl monitors -j | jq -r '.[].name')
[ "${#MONITORS[@]}" -eq 0 ] && exit 1

if [ "${#MONITORS[@]}" -eq 1 ]; then
    MON_CHOICE="${MONITORS[0]}"
else
    MON_ROW=0
    for i in "${!MONITORS[@]}"; do
        if [ "${MONITORS[$i]}" == "$FOCUSED_MON" ]; then
            MON_ROW=$i
            break
        fi
    done

    MON_CHOICE=$(printf '%s\n' "${MONITORS[@]}" | \
        rofi -dmenu -i -selected-row "$MON_ROW" -p "Monitor:" \
            -theme "$THEME" \
            -theme-str '
                window { width: 320px; }
                entry { enabled: false; }
                element-icon { enabled: false; }
                listview { lines: 4; }
            ')
    [ -z "$MON_CHOICE" ] && exit 0
fi

FIT_MODES=(cover contain fill tile)
FIT_ROW=0
CURRENT_FIT=$("$WALLPAPERS" fit "$MON_CHOICE")
for i in "${!FIT_MODES[@]}"; do
    if [ "${FIT_MODES[$i]}" == "$CURRENT_FIT" ]; then
        FIT_ROW=$i
        break
    fi
done

FIT_CHOICE=$(printf '%s\n' "${FIT_MODES[@]}" | \
    rofi -dmenu -i -selected-row "$FIT_ROW" -p "Fit mode:" \
        -theme "$THEME" \
        -theme-str '
            window { width: 320px; }
            entry { enabled: false; }
            element-icon { enabled: false; }
            listview { lines: 4; }
        ')

[ -z "$FIT_CHOICE" ] && exit 0

if ! "$WALLPAPERS" set "$MON_CHOICE" "$WALL_PATH" "$FIT_CHOICE"; then
    rofi -e "Could not apply wallpaper. Is hyprpaper running?" -theme "$THEME" \
        >/dev/null 2>&1
    exit 1
fi
