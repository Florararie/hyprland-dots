# hyprland-dots

An install script is included. It works both on an existing desktop and on a fresh Arch install that only has a TTY: it installs the compositor, portals, audio/network/Bluetooth stacks, fonts, icons and cursor themes, the Quickshell/Wayle helpers, then backs up any existing configuration and copies the dotfiles in.

Requirements: Arch Linux (or an Arch-based distro), a normal user with `sudo`, and an internet connection. A GPU driver suitable for Wayland is expected to be present already; the script does not install kernel/GPU drivers.

Install Script: [View](/Install.sh) - [Download](https://raw.githubusercontent.com/Florararie/hyprland-dots/refs/heads/main/Install.sh)

Alternatively run like so

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/Florararie/hyprland-dots/refs/heads/main/Install.sh)"
```

The script asks before each stage (system upgrade, repository packages, AUR packages) and can be re-run safely; `pacman --needed` skips packages that are already installed. If no AUR helper exists it builds `paru-bin`, then uses it for `wayle-bin`, `qt6ct-kde`, `pwvucontrol`, `bibata-cursor-theme` and `catppuccin-gtk-theme-mocha`. NetworkManager and Bluetooth are enabled so the bar panels have data on a fresh install.

There is no display manager in this setup. From a TTY, log in and run `Hyprland`; or select the Hyprland session in whichever display manager you use.

<img src="/preview/desktop.png"/>

## Bar / Shell

By default uses a custom Quickshell configuration. But ships Wayle and my config with it as a fallback
If you want to use something else though, go ahead. I aint your mother :p

## Layout

The default layout is `lua:pages` (`~/.config/hypr/config/layouts.lua`). It puts 3 tiled windows on each page in a dwindle-style tile. Windows 4-6 make page 2, and so on. Only the page with the focused window is on screen. Focusing a window on another page slides that page in. Essentially a hybrid of Scrolling + Dwindle.

## Monitor Configuration
This setup is configured for two monitors named `DP-2` (primary) and `HDMI-A-1` (secondary).
If your monitor names differ you will need to update them in the following files:

- `~/.config/hypr/config/monitors.lua`
- `~/.config/hypr/config/rules.lua`
- `~/.config/hypr/hyprlock.conf`

Run `hyprctl monitors` to find your monitor names. The Quickshell bar and its per-monitor layouts adapt to whatever monitors exist.
