#!/usr/bin/env bash

DELAY=0
THEME=~/.config/hypr/rofi/main.rasi
SAVEDIR=~/Pictures/Screenshots
SOUND_FILE="/usr/share/sounds/freedesktop/stereo/camera-shutter.oga"

mkdir -p "$SAVEDIR"

cleanup() {
    killhyprpicker
}

trap cleanup EXIT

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
        else
            rofi -e "❌ Invalid input. Please enter a number - (EG: 5)" -theme "$THEME"
        fi
    done
}

freezescreen() {
    hyprpicker -rz &
    sleep 0.2
}

killhyprpicker() {
    pidof -q hyprpicker && pkill hyprpicker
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

if [ "$DELAY" -gt 0 ]; then
    for ((i=DELAY; i>0; i--)); do
        notify-send -t 1000 -a "Screenshot Countdown" "🕒 Screenshot in ${i}..."
        sleep 1
    done
fi

TIMESTAMP=$(date +%Y-%m-%d_%H-%M-%S)
OUTFILE="$SAVEDIR/screenshot_$TIMESTAMP.png"

focused_monitor=$(hyprctl monitors -j | jq -r '.[] | select(.focused == true) | .name')

case "$choice" in
    "🖥️  Full Screen")
        grim -o "$focused_monitor" "$OUTFILE"
        ;;
    "🪟  Current Window")
        geom=$(hyprctl activewindow -j | jq -r '"\\(.at[0]),\\(.at[1]) \\(.size[0])x\\(.size[1])"')
        grim -g "$geom" "$OUTFILE"
        ;;
    # I stole this from grimblast lmao
    "📐  Select Window")
        freezescreen
        fullscreen_workspaces="$(hyprctl workspaces -j | jq -r 'map(select(.hasfullscreen) | .id)')"
        active_workspaces="$(hyprctl monitors -j | jq -r '[(foreach .[] as $monitor (0; if $monitor.specialWorkspace.name == "" then $monitor.activeWorkspace else $monitor.specialWorkspace end)).id]')"
        geom=$(hyprctl clients -j | jq -r \
            --argjson workspaces "$active_workspaces" \
            --argjson fullscreenWorkspaces "$fullscreen_workspaces" \
            'map(select(([.workspace.id] | inside($workspaces)) and ([.workspace.id] | inside($fullscreenWorkspaces) | not) or .fullscreen > 0)) | .[] | "\\(.at[0]),\\(.at[1]) \\(.size[0])x\\(.size[1])"' | slurp)
        killhyprpicker
        [ -z "$geom" ] && exit 0
        grim -g "$geom" "$OUTFILE"
        ;;
    "✂️  Region")
        freezescreen
        geom=$(slurp)
        killhyprpicker
        [ -z "$geom" ] && exit 0
        grim -g "$geom" "$OUTFILE"
        ;;
esac

if [ -f "$OUTFILE" ]; then
    #[ -f "$SOUND_FILE" ] && paplay "$SOUND_FILE" # this can be obnoxious
    wl-copy < "$OUTFILE"
    #notify-send -t 5000 -i "$OUTFILE" "Screenshot" "Saved to: $OUTFILE"
    hyprctl notify -1 5000 "rgb(d699b6)" "Saved to: $OUTFILE"
fi
