#!/usr/bin/env bash

WALLDIR=~/.config/hypr/images/wallpapers
CONF=~/.config/hypr/hyprpaper.conf
THEME=~/.config/hypr/rofi/main.rasi

mapfile -t WALLS < <(find "$WALLDIR" -maxdepth 1 -type f \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.gif' \) -printf '%f\n' | sort)
[ "${#WALLS[@]}" -eq 0 ] && exit 1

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

FOCUSED_MON=$(hyprctl monitors -j | jq -r '.[] | select(.focused == true) | .name')
WALL_ROW=0
if [ -n "$FOCUSED_MON" ]; then
    CURRENT_WALL=$(get_conf_val "$FOCUSED_MON" "path")
    CURRENT_BASE=$(basename "$CURRENT_WALL")
    for i in "${!WALLS[@]}"; do
        if [[ "${WALLS[$i]}" == "$CURRENT_BASE" ]]; then
            WALL_ROW=$i
            break
        fi
    done
fi

WALL_INDEX=$(
    for wall in "${WALLS[@]}"; do
        clean_name="${wall%.*}"
        printf '%s\0icon\x1f%s/%s\n' "$clean_name" "$WALLDIR" "$wall"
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
WALL_CHOICE="${WALLS[$WALL_INDEX]}"
WALL_PATH="$WALLDIR/$WALL_CHOICE"

mapfile -t MONITORS < <(
    hyprctl monitors | awk '/Monitor/ {print $2}'
)

if [ "${#MONITORS[@]}" -eq 1 ]; then
    MON_CHOICE="${MONITORS[0]}"
else
    MON_ROW=0
    for i in "${!MONITORS[@]}"; do
        if [[ "${MONITORS[$i]}" == "$FOCUSED_MON" ]]; then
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
CURRENT_FIT=$(get_conf_val "$MON_CHOICE" "fit_mode")
for i in "${!FIT_MODES[@]}"; do
    if [[ "${FIT_MODES[$i]}" == "$CURRENT_FIT" ]]; then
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

hyprctl hyprpaper wallpaper "$MON_CHOICE, $WALL_PATH, $FIT_CHOICE"

if [ ! -f "$CONF" ]; then
    cat > "$CONF" <<EOF
splash = false
ipc = true
EOF
fi

sed -i "/wallpaper {/,/}/ { /monitor = $MON_CHOICE/ { d; }; /wallpaper {/ { :a; N; /}/! ba; /monitor = $MON_CHOICE/d; } }" "$CONF"
sed -i '/^$/N; /^\n$/D' "$CONF"
sed -i -e :a -e '/^\n*$/{$d;N;ba' -e '}' "$CONF"
cat >> "$CONF" <<EOF

wallpaper {
    monitor = $MON_CHOICE
    path = $WALL_PATH
    fit_mode = $FIT_CHOICE
}
EOF