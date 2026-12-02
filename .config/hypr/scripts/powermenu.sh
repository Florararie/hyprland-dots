#!/usr/bin/env bash

THEME=~/.config/hypr/rofi/main.rasi

show_menu() {
    options=(
        "  Shutdown"
        "  Reboot"
        "  Lock"
        "  Suspend"
        "  Logout"
    )
    printf '%s\n' "${options[@]}"
}

confirm_action() {
    local action=$1
    local answer

    answer=$(printf '  Yes\n  No\n' | rofi -dmenu -i -p "Confirm $action?" \
        -theme "$THEME" \
        -theme-str '
            window { width: 320px; }
            entry { enabled: false; }
            element-icon { enabled: false; }
            listview { lines: 2; }
        ')

    [[ "$answer" == "  Yes" ]]
}

choice=$(show_menu | rofi -dmenu -i -p "Power Menu:" \
    -theme "$THEME" \
    -theme-str 'element-icon { enabled: false; } entry { placeholder: "Select action..."; }')

[ -z "$choice" ] && exit 0

case "$choice" in
    "  Shutdown")
        if confirm_action "shutdown"; then
            hyprshutdown -t 'Shutting down...' --post-cmd 'systemctl poweroff' &
            exit 0
        fi
        ;;
    "  Reboot")
        if confirm_action "reboot"; then
            hyprshutdown -t 'Restarting...' --post-cmd 'systemctl reboot' &
            exit 0
        fi
        ;;
    "  Lock")
        loginctl lock-session &
        exit 0
        ;;
    "  Suspend")
        if confirm_action "suspend"; then
            systemctl suspend &
            exit 0
        fi
        ;;
    "  Logout")
        if confirm_action "logout"; then
            hyprshutdown &
            exit 0
        fi
        ;;
esac