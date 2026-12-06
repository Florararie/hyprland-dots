-- See https://wiki.hypr.land/configuring/core/autostart

hl.on("hyprland.start", function () 
    hl.exec_cmd("kill kded6")
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd("hypridle -c ~/.config/hypr/hypridle.conf")

    -- Clipboard history for the quickshell clipboard panel. Guarded so a
    -- manual quickshell start does not create a second pair of watchers.
    hl.exec_cmd("sh -c 'command -v cliphist >/dev/null 2>&1 || exit 0; "
        .. "pgrep -xf \"wl-paste --type text --watch cliphist store\" >/dev/null "
        .. "|| (wl-paste --type text --watch cliphist store >/dev/null 2>&1 &); "
        .. "pgrep -xf \"wl-paste --type image --watch cliphist store\" >/dev/null "
        .. "|| (wl-paste --type image --watch cliphist store >/dev/null 2>&1 &)'")
    
    -- Choose only one
    hl.exec_cmd("quickshell")
    --hl.exec_cmd("wayle panel start")
        
    -- Choose only one
    hl.exec_cmd("/usr/lib/hyprpolkitagent/hyprpolkitagent")
    --hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")

    -- Cursors
    hl.exec_cmd("hyprctl setcursor " .. os.getenv("HYPRCURSOR_THEME") .. " " .. os.getenv("HYPRCURSOR_SIZE"))
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme '" .. os.getenv("XCURSOR_THEME") .. "'")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-size " .. os.getenv("XCURSOR_SIZE"))
end)