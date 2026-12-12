#!/usr/bin/env bash

# Rofi frontend for the Quickshell screenshot engine. This only chooses a mode
# and delay; geometry, capture, notifications and clipboard handling live in
# ~/.config/quickshell/scripts/screenshot.sh.

set -u

ENGINE=${SCREENSHOT_SCRIPT:-$HOME/.config/quickshell/scripts/screenshot.sh}
THEME=${SCREENSHOT_THEME:-$HOME/.config/hypr/rofi/main.rasi}
DELAY=0

[ -x "$ENGINE" ] || {
    rofi -e "Screenshot engine not found: $ENGINE" -theme "$THEME" >/dev/null 2>&1
    exit 1
}

show_menu() {
    local current_delay=$1
    options=(
        "🖥️  Full Screen"
        "🪟  Current Window"
        "📐  Select Window"
        "✂️  Region"
        "⏱️  Set Delay [${current_delay}s]"
    )
    printf '%s\n' "${options[@]}"
}

set_delay() {
    local current_delay=$1
    while true; do
        delay_input=$(rofi -dmenu -p "Delay (current: ${current_delay}s):" \
            -theme "$THEME" \
            -theme-str '
                listview { enabled: false; }
                entry { placeholder: "Enter seconds (e.g. 5)..."; }
            ')
        [ -z "$delay_input" ] && return 1
        if echo "$delay_input" | grep -qE '^[0-9]+$'; then
            DELAY=$delay_input
            return 0
        fi
        rofi -e "❌ Invalid input. Please enter a number - (EG: 5)" -theme "$THEME"
    done
}

SELECTED_ROW=0

while true; do
    choice=$(show_menu "$DELAY" | rofi -dmenu -i -p "Screenshot:" \
        -selected-row "$SELECTED_ROW" \
        -theme "$THEME" \
        -theme-str '
            element-icon { enabled: false; }
            entry { placeholder: "Select capture mode..."; }
        ')
    [ -z "$choice" ] && exit 0

    if [[ "$choice" == *"Set Delay"* ]]; then
        set_delay "$DELAY"
        SELECTED_ROW=4
        continue
    fi

    break
done

case "$choice" in
    "🖥️  Full Screen")     mode=full ;;
    "🪟  Current Window")  mode=window ;;
    "📐  Select Window")   mode=select ;;
    "✂️  Region")          mode=region ;;
    *) exit 1 ;;
esac

if [ "$mode" = "select" ] || [ "$mode" = "region" ]; then
    SCREENSHOT_FREEZE=1 exec "$ENGINE" "$mode" "$DELAY"
fi
exec "$ENGINE" "$mode" "$DELAY"
