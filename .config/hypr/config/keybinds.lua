-- Set programs that you use
local browser = "firefox"
local terminal = "kitty"
local fileManager = "pcmanfm-qt"
local taskmanager = "tux-manager"

local function ipc(target, action, fallback)
    local cmd = "if pgrep -x quickshell >/dev/null; then quickshell ipc call "
                .. target .. " " .. action
    if fallback and fallback ~= "" then
        cmd = cmd .. "; else " .. fallback
    end
    return cmd .. "; fi"
end

local function panel(quickshellAction, fallback)
    return ipc("shell", quickshellAction, fallback)
end

local powermenu = panel("power", "~/.config/hypr/scripts/powermenu.sh")
local screenshot = panel("screenshot", "~/.config/hypr/scripts/screenshot-rofi.sh")
local launcher = panel("launcher", "rofi -show drun -theme ~/.config/hypr/rofi/main.rasi")
local settings = panel("settingsPanel", "wayle panel settings")
local wallpaper = panel("wallpaper", "~/.config/hypr/scripts/wallpaper-rofi.sh")
local emoji = ipc("emoji", "toggle")

-- https://wiki.hypr.land/configuring/core/config-options/#input
hl.config({
    input = {
        kb_layout     = "us",
        follow_mouse  = 1,
        sensitivity   = 0,
        accel_profile = "flat",
    },
})

-- Example binds, see https://wiki.hypr.land/configuring/core/binds for more
local mainMod = "SUPER" -- Sets "Windows" key as main modifier

hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.window.kill())
hl.bind(mainMod .. " + SHIFT + X", hl.dsp.exec_cmd(powermenu))
hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd(launcher))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(emoji))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("loginctl lock-session"))
hl.bind(mainMod .. " + X", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + DELETE", hl.dsp.exec_cmd(screenshot))
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd(wallpaper))
hl.bind(mainMod .. " + SHIFT + E", hl.dsp.exec_cmd(settings))
hl.bind("CONTROL + SHIFT + ESCAPE", hl.dsp.exec_cmd(taskmanager))
hl.bind("CONTROL + SHIFT + R", hl.dsp.reload_config())

-- Thank fucking god I dont need a script for this anymore
hl.bind(mainMod .. " + SHIFT + SPACE", function()
    hl.dispatch(hl.dsp.window.float({ action = "toggle" }))
    local win = hl.get_window("active")
    if win.floating then
        local monitor = hl.get_monitor("current")
        local w = math.floor(monitor.width * 0.5)
        local h = math.floor(monitor.height * 0.5)
        hl.dispatch(hl.dsp.window.resize({ x = w, y = h, relative = false }))
        hl.dispatch(hl.dsp.window.center())
    end
end)

hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ action = "toggle" }))

-- Move focus with mainMod + SHIFT + arrow keys.
-- The pages layout handles these itself, so arrows wrap to the next/prev page.
local function focus(direction)
    local win = hl.get_active_window()
    if win and win.layout and win.layout.name == "lua:pages" then
        hl.dispatch(hl.dsp.layout("focus " .. direction))
    else
        hl.dispatch(hl.dsp.focus({ direction = direction }))
    end
end
hl.bind(mainMod .. " + left",  function() focus("left") end)
hl.bind(mainMod .. " + right", function() focus("right") end)
hl.bind(mainMod .. " + up",    function() focus("up") end)
hl.bind(mainMod .. " + down",  function() focus("down") end)

-- Jump between pages of the lua:pages layout
hl.bind(mainMod .. " + ALT + left",  hl.dsp.layout("page prev"))
hl.bind(mainMod .. " + ALT + right", hl.dsp.layout("page next"))

-- Move windows with mainMod + SHIFT + arrow keys.
-- The pages layout swaps windows between its own slots.
local function move_window(direction)
    local win = hl.get_active_window()
    if win and win.layout and win.layout.name == "lua:pages" then
        hl.dispatch(hl.dsp.layout("move " .. direction))
    else
        hl.dispatch(hl.dsp.window.move({ direction = direction }))
    end
end
hl.bind(mainMod .. " + SHIFT + left",  function() move_window("left") end)
hl.bind(mainMod .. " + SHIFT + right", function() move_window("right") end)
hl.bind(mainMod .. " + SHIFT + up",    function() move_window("up") end)
hl.bind(mainMod .. " + SHIFT + down",  function() move_window("down") end)

-- Switch workspaces with mainMod + [1-0] (0 = 10)
-- Move active window to a workspace with mainMod + SHIFT + [1-0] (0 = 10)
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i, follow = false }))
end

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + TAB", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + SHIFT + TAB",   hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging.
-- On a pages workspace, tell the layout before the drag starts so it can
-- keep the grabbed window's slot free and put it back on drop.
hl.bind(mainMod .. " + mouse:272", function()
    local win = hl.get_active_window()
    if win and not win.floating and win.layout and win.layout.name == "lua:pages" then
        hl.dispatch(hl.dsp.layout("drag begin"))
    end
    hl.dispatch(hl.dsp.window.drag())
end, { mouse = true })

-- The pages layout resizes its own slots; floating windows use native resize.
local pages_resizing = false
hl.bind(mainMod .. " + mouse:273", function()
    local win = hl.get_active_window()
    if win and not win.floating and win.layout and win.layout.name == "lua:pages" then
        pages_resizing = true
        hl.dispatch(hl.dsp.layout("resize begin"))
    else
        hl.dispatch(hl.dsp.window.resize())
    end
end, { mouse = true })
hl.bind(mainMod .. " + mouse:273", function()
    if pages_resizing then
        pages_resizing = false
        hl.dispatch(hl.dsp.layout("resize end"))
    end
end, { release = true })

-- Laptop multimedia keys for volume and LCD brightness
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",     hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",  hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown",hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                  { locked = true, repeating = true })

-- Requires playerctl
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
