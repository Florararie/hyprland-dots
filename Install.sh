#!/usr/bin/env bash

set -euo pipefail
trap 'echo "Setup failed. Check the output above."' ERR


if [[ $EUID -eq 0 ]]; then
    echo "Run this as your normal user, not as root." >&2
    exit 1
fi
if [[ ! -f /etc/arch-release ]]; then
    echo "This script targets Arch Linux (and Arch-based distros)." >&2
    exit 1
fi

CONFIG_DIR="$HOME/.config"
LOCAL_DIR="$HOME/.local/share"
REPO_URL="https://github.com/Florararie/hyprland-dots"

SCRIPT_DIR=""
if [[ -n "${BASH_SOURCE[0]:-}" && -f "${BASH_SOURCE[0]}" ]]; then
    SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
fi
if [[ -n "$SCRIPT_DIR" && -d "$SCRIPT_DIR/.git" \
      && -f "$SCRIPT_DIR/.config/hypr/hyprland.lua" ]]; then
    REPO_DIR="$SCRIPT_DIR"
    echo "Using the local checkout at $REPO_DIR"
else
    REPO_DIR="$HOME/hyprland-dots"
fi


confirm() {
    local prompt="$1" default="${2:-y}" reply
    if [[ "$default" == "y" ]]; then
        prompt="$prompt [Y/n]: "
    else
        prompt="$prompt [y/N]: "
    fi
    read -rp "$prompt" reply
    reply="${reply:-$default}"
    [[ "$reply" =~ ^[Yy] ]]
}


backup_if_exists() {
    local target="$1"
    [ -e "$target" ] || return 0
    local backup="${target}.bak"
    local i=1
    if [ -e "$backup" ]; then
        while [ -e "${backup} (${i})" ]; do
            ((i++))
        done
        backup="${backup} (${i})"
    fi
    echo "Backing up $target to $backup"
    mv "$target" "$backup"
}


command -v sudo >/dev/null 2>&1 || {
    echo "sudo is required but missing." >&2
    exit 1
}
sudo -v


echo ""
echo "Installing base prerequisites (git, rsync, base-devel)..."
sudo pacman -S --needed --noconfirm git rsync base-devel


echo ""
if confirm "Run a full system upgrade first (recommended)?" y; then
    sudo pacman -Syu --noconfirm
else
    echo "Skipping the upgrade. Avoid installing packages on a stale system (partial upgrades are unsupported)."
fi


pacman_packages=(
    # Compositor and desktop services
    hyprland
    hypridle
    hyprlock
    xdg-utils
    hyprpaper
    hyprpicker
    hyprshutdown
    hyprpolkitagent
    polkit-kde-agent
    xdg-desktop-portal-gtk
    xdg-desktop-portal-kde
    xdg-desktop-portal-hyprland

    # Shell + widgets
    cava
    matugen
    quickshell

    # Audio
    pipewire
    alsa-utils
    wireplumber
    alsa-ucm-conf
    pipewire-alsa
    pipewire-pulse

    # Network and Bluetooth panels
    bluez
    bluez-utils
    python-dbus
    networkmanager
    wpa_supplicant
    python-gobject

    # Screenshots and clipboard
    grim
    wtype
    slurp
    cliphist
    wl-clipboard

    # Scripts and keybinds
    jq
    curl
    python
    iso-codes
    playerctl
    libnotify
    brightnessctl
    pacman-contrib

    # Power, battery and night light
    upower
    hyprsunset
    power-profiles-daemon

    # Qt / GTK theming, cursors and icons
    qt5ct
    breeze
    qt5-wayland
    qt6-wayland
    breeze-icons
    breeze-cursors

    # Fonts
    ttf-hack
    noto-fonts
    noto-fonts-emoji
    ttf-jetbrains-mono
    ttf-jetbrains-mono-nerd
    gsettings-desktop-schemas

    # Applications
    rofi
    lact
    kitty
    firefox
    tumbler
    nwg-look
    pcmanfm-qt
    tuxmanager
    xdg-user-dirs
)

aur_packages=(
    wayle-bin                        # fallback bar/panel
    qt6ct-kde                        # Qt6 theme settings
    pwvucontrol
    python-holidays
    bibata-cursor-theme
    catppuccin-gtk-theme-mocha
)


echo ""
if confirm "Install the desktop packages (Hyprland, shell, audio, network, fonts)?" y; then
    sudo pacman -S --needed --noconfirm "${pacman_packages[@]}"
fi


echo ""
if confirm "Install the AUR packages (fallback panel, cursor theme, etc.)?" y; then
    aur_helper=""
    if command -v paru >/dev/null 2>&1; then
        aur_helper="paru"
    elif command -v yay >/dev/null 2>&1; then
        aur_helper="yay"
    else
        echo "No AUR helper found, building paru-bin..."
        build_dir=$(mktemp -d)
        git clone --depth=1 https://aur.archlinux.org/paru-bin.git "$build_dir/paru-bin"
        (cd "$build_dir/paru-bin" && makepkg -si --noconfirm)
        rm -rf "$build_dir"
        aur_helper="paru"
    fi

    aur_flags=(--needed --noconfirm)
    [[ "$aur_helper" == "paru" ]] && aur_flags+=(--skipreview)

    sudo -v
    "$aur_helper" -S "${aur_flags[@]}" "${aur_packages[@]}"
fi


echo ""
if [[ -d "$REPO_DIR/.git" ]]; then
    echo "Updating existing hyprland-dots repo..."
    git -C "$REPO_DIR" diff --quiet || echo "Local changes detected"
    git -C "$REPO_DIR" pull --ff-only \
        || echo "Could not fast-forward $REPO_DIR; using the local checkout as-is."
elif [[ -e "$REPO_DIR" ]]; then
    echo "Error: $REPO_DIR exists but is not a git checkout." >&2
    echo "Move it away and re-run, or run this script from an existing checkout." >&2
    exit 1
else
    echo "Cloning hyprland dots..."
    git clone "$REPO_URL" "$REPO_DIR"
fi


if [ ! -d "$REPO_DIR/.config/hypr" ]; then
    echo ""
    echo "Error: hypr config not found in repo" >&2
    exit 1
fi


echo ""
mkdir -p "$CONFIG_DIR" "$LOCAL_DIR"
backup_if_exists "$CONFIG_DIR/hypr"
backup_if_exists "$CONFIG_DIR/wayle"
backup_if_exists "$CONFIG_DIR/quickshell"
backup_if_exists "$CONFIG_DIR/qt5ct"
backup_if_exists "$CONFIG_DIR/qt6ct"
backup_if_exists "$CONFIG_DIR/kitty"
backup_if_exists "$CONFIG_DIR/xdg-desktop-portal"
backup_if_exists "$LOCAL_DIR/color-schemes"


rsync -a "$REPO_DIR/.config/hypr/" "$CONFIG_DIR/hypr/"
rsync -a "$REPO_DIR/.config/wayle/" "$CONFIG_DIR/wayle/"
rsync -a "$REPO_DIR/.config/quickshell/" "$CONFIG_DIR/quickshell/"
rsync -a "$REPO_DIR/.config/qt5ct/" "$CONFIG_DIR/qt5ct/"
rsync -a "$REPO_DIR/.config/qt6ct/" "$CONFIG_DIR/qt6ct/"
rsync -a "$REPO_DIR/.config/kitty/" "$CONFIG_DIR/kitty/"
rsync -a "$REPO_DIR/.config/xdg-desktop-portal/" "$CONFIG_DIR/xdg-desktop-portal/"
rsync -a "$REPO_DIR/.local/share/color-schemes/" "$LOCAL_DIR/color-schemes/"

# rsync keeps modes, but be explicit in case the checkout lost them.
find "$CONFIG_DIR/hypr/scripts" "$CONFIG_DIR/quickshell/scripts" \
    -type f -name '*.sh' -exec chmod +x {} +


echo ""
mkdir -p "$HOME/Pictures/Screenshots"
if command -v xdg-user-dirs-update >/dev/null 2>&1; then
    xdg-user-dirs-update
fi

echo ""
if confirm "Enable NetworkManager and Bluetooth services now?" y; then
    sudo -v
    for unit in NetworkManager bluetooth; do
        if systemctl cat "${unit}.service" >/dev/null 2>&1; then
            sudo systemctl enable --now "${unit}.service"
        fi
    done
fi


echo ""
echo "Hyprland dotfiles setup complete."
echo ""
echo "There is no display manager baked into this setup. Either:"
echo "  - log in on a TTY and run: Hyprland"
echo "  - or pick the Hyprland session in your display manager and log in."
echo ""
echo "Useful first binds: SUPER+RETURN terminal, SUPER+D launcher,"
echo "SUPER+SHIFT+E settings, SUPER+DELETE screenshots."
echo ""
echo "If your monitor names are not DP-2 / HDMI-A-1, edit"
echo "$HOME/.config/hypr/config/monitors.lua (and rules.lua, hyprlock.conf)."
echo ""
echo "Enjoy  ~  <3"

missing=()
for cmd in Hyprland hyprctl hyprpaper hypridle hyprlock hyprshutdown \
           quickshell kitty firefox rofi grim slurp wl-copy cliphist jq cava \
           matugen nmcli wpctl hyprsunset powerprofilesctl; do
    command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
done
if [ "${#missing[@]}" -gt 0 ]; then
    echo ""
    echo "Warning: these commands are still missing (install was skipped or failed):"
    printf '  %s\n' "${missing[@]}"
fi