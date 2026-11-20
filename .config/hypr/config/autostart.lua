-- See https://wiki.hypr.land/configuring/core/autostart

hl.on("hyprland.start", function () 
    hl.exec_cmd("kill kded6")
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd("hypridle -c ~/.config/hypr/hypridle.conf")

    -- Choose only one
    hl.exec_cmd("wayle panel start")
    --hl.exec_cmd("qs -c noctalia-shell")
        
    -- Choose only one
    --hl.exec_cmd("/usr/lib/hyprpolkitagent/hyprpolkitagent")
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")
    --hl.exec_cmd("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")

    -- Cursors
    hl.exec_cmd("hyprctl setcursor " .. os.getenv("HYPRCURSOR_THEME") .. " " .. os.getenv("HYPRCURSOR_SIZE"))
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme '" .. os.getenv("XCURSOR_THEME") .. "'")
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-size " .. os.getenv("XCURSOR_SIZE"))
end)
