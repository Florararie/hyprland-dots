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

Bar modules are added from Settings → Bar layout. Alongside the original modules the shell ships clipboard history (cliphist), an emoji picker with search, weather (Open-Meteo needs no API key; WeatherAPI.com and OpenWeatherMap use a key), battery plus power profiles, a night light toggle (hyprsunset) and CPU, memory, disk and network monitors. Each one is optional, so the bar stays as it is until you add them.

Behaviour toggles live in Settings → Behaviour: launcher calculator and usage ranking, idle inhibition during playback, notification history, night light temperature, and the weather provider, city, key, units and refresh rate. Clipboard history is recorded by `wl-paste --watch cliphist store`, started automatically with the session.

## Monitor Configuration
This setup is configured for two monitors named `DP-2` (primary) and `HDMI-A-1` (secondary).
If your monitor names differ you will need to update them in the following files:

- `~/.config/hypr/config/monitors.lua`
- `~/.config/hypr/config/rules.lua`
- `~/.config/hypr/hyprlock.conf`

Run `hyprctl monitors` to find your monitor names. The Quickshell bar and its per-monitor layouts adapt to whatever monitors exist.
