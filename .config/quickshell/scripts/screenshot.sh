#!/usr/bin/env bash

#   screenshot.sh <mode> [delay] [color] [format] [quality] [outfile]
#
# mode is full, window, select or region. color is a bare rrggbb accent used
# by notifications, passed by the shell so the script does not duplicate the
# palette. format is png (default) or jpeg; quality is the 1-100 JPEG quality
# and is ignored for PNG. outfile overrides the generated path so IPC callers
# can report where the capture went.

set -u

SAVEDIR=${SCREENSHOT_DIR:-$HOME/Pictures/Screenshots}
mode=${1:-full}
delay=${2:-0}
color=${3:-d699b6}
format=${4:-png}
quality=${5:-}
outfile=${6:-}
[[ $color =~ ^[0-9a-fA-F]{6}$ ]] || color=d699b6

notify() {
    hyprctl notify -1 4000 "rgb($color)" "$1" >/dev/null 2>&1
}

countdown_notify() {
    if command -v notify-send >/dev/null 2>&1; then
        notify-send -t 1000 -a "Screenshot Countdown" "🕒 Screenshot in $1..." \
            >/dev/null 2>&1
    else
                    hyprctl notify 1 1000 "rgb($color)" "🕒 Screenshot in $1..." \
            >/dev/null 2>&1
    fi
}

fail() {
    hyprctl notify -1 5000 "rgb(e06b7a)" "$1" >/dev/null 2>&1
    exit 1
}

case "$format" in
    jpg|JPG|jpeg|JPEG) format=jpeg ;;
    png|PNG) format=png ;;
    *) fail "Screenshot failed: unsupported format '$format'" ;;
esac

if [ "$format" = jpeg ]; then
    case "$quality" in
        ''|*[!0-9]*) quality=80 ;;
        *) quality=$((10#$quality)) ;;
    esac
    [ "$quality" -ge 1 ] || quality=1
    [ "$quality" -le 100 ] || quality=100
else
    quality=
fi

command -v grim >/dev/null 2>&1 || fail "Screenshot failed: grim is missing"
mkdir -p "$SAVEDIR" || fail "Screenshot failed: cannot create $SAVEDIR"

if [ -n "$outfile" ]; then
    ext=png
    [ "$format" = jpeg ] && ext=jpg
    case "$outfile" in
        *."$ext") ;;
        *) outfile="${outfile%.*}.$ext" ;;
    esac
    mkdir -p "$(dirname "$outfile")" \
        || fail "Screenshot failed: cannot create ${outfile%/*}"
fi

# Detach from any inherited streams before doing real work.
exec </dev/null >/dev/null 2>&1

case "$delay" in
    ''|*[!0-9]*) delay=0 ;;
esac
if [ "$delay" -gt 0 ]; then
    for ((i = delay; i > 0; i--)); do
        countdown_notify "$i"
        sleep 1
    done
fi

# The Rofi frontend freezes the screen while its window/region picker runs.
# The QML menu does not set this; freeze only once the countdown is over.
freeze_pid=""
cleanup_freeze() {
    [ -n "$freeze_pid" ] && kill "$freeze_pid" 2>/dev/null
}
trap cleanup_freeze EXIT
if [ "${SCREENSHOT_FREEZE:-0}" = "1" ] \
        && [ "$mode" != "full" ] && [ "$mode" != "window" ] \
        && command -v hyprpicker >/dev/null 2>&1; then
    hyprpicker -rz >/dev/null 2>&1 &
    freeze_pid=$!
    sleep 0.2
fi

if [ -z "$outfile" ]; then
    ext=png
    [ "$format" = jpeg ] && ext=jpg
    outfile="$SAVEDIR/screenshot_$(date +%Y-%m-%d_%H-%M-%S).$ext"
fi

grim_args=(-t "$format")
[ "$format" = jpeg ] && grim_args+=(-q "$quality")

focused_monitor() {
    hyprctl monitors -j | jq -r '.[] | select(.focused == true) | .name'
}

active_geometry() {
    hyprctl activewindow -j | jq -r '"\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"'
}

# Window geometry from the visible clients, borrowed from grimblast's
# approach: only clients on a visible workspace. A workspace with a fullscreen
# window contributes just that window; fullscreen clients on other workspaces
# stay out. The parentheses matter: `and` binds tighter than `or`.
selected_window_geometry() {
    local fullscreen_workspaces active_workspaces
    fullscreen_workspaces="$(hyprctl workspaces -j | jq -r 'map(select(.hasfullscreen) | .id)')"
    active_workspaces="$(hyprctl monitors -j | jq -r '[(foreach .[] as $monitor (0; if $monitor.specialWorkspace.name == "" then $monitor.activeWorkspace else $monitor.specialWorkspace end)).id]')"
    hyprctl clients -j | jq -r \
        --argjson workspaces "$active_workspaces" \
        --argjson fullscreenWorkspaces "$fullscreen_workspaces" \
        'map(select(([.workspace.id] | inside($workspaces)) and (([.workspace.id] | inside($fullscreenWorkspaces) | not) or .fullscreen > 0))) | .[] | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"' \
        | slurp
}

case "$mode" in
    full)
        monitor="$(focused_monitor)"
        [ -n "$monitor" ] || fail "Screenshot failed: no focused monitor"
        grim "${grim_args[@]}" -o "$monitor" "$outfile" || fail "Screenshot failed"
        ;;
    window)
        geometry="$(active_geometry)"
        [ -n "$geometry" ] || fail "Screenshot failed: no active window"
        grim "${grim_args[@]}" -g "$geometry" "$outfile" || fail "Screenshot failed"
        ;;
    select)
        geometry="$(selected_window_geometry)"
        # Empty geometry means the selection was cancelled, not an error.
        [ -n "$geometry" ] || exit 0
        grim "${grim_args[@]}" -g "$geometry" "$outfile" || fail "Screenshot failed"
        ;;
    region)
        geometry="$(slurp)"
        [ -n "$geometry" ] || exit 0
        grim "${grim_args[@]}" -g "$geometry" "$outfile" || fail "Screenshot failed"
        ;;
    *)
        echo "usage: screenshot.sh full|window|select|region [delay] [color] [png|jpeg] [quality] [outfile]" >&2
        exit 2
        ;;
esac

[ -f "$outfile" ] || fail "Screenshot failed"
wl-copy < "$outfile" >/dev/null 2>&1 &
notify "Saved: $(basename "$outfile")"
