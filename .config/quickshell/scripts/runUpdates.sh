#!/usr/bin/env bash

# Provided by: https://github.com/JJDizz1L
# Sourced from: https://github.com/Jas-SinghFSU/HyprPanel

update_flatpak() {
    if command -v flatpak &>/dev/null; then
        echo "Updating Flatpak packages..."
        flatpak update -y
    fi
}

install_arch_updates() {
    echo "Updating Arch & AUR packages..."
    if command -v paru &>/dev/null; then
        paru -Syu || return 1
    elif command -v yay &>/dev/null; then
        yay -Syu || return 1
    else
        echo "No AUR helper found, running pacman..."
        sudo pacman -Syu || return 1
    fi
    update_flatpak
    echo "Done with Arch & AUR updates."
}

install_ubuntu_updates() {
    echo "Updating Ubuntu system..."
    sudo apt update && sudo apt upgrade -y || return 1
    update_flatpak
    echo "Done with Ubuntu updates."
}

install_fedora_updates() {
    echo "Updating Fedora system..."
    sudo dnf update -y || return 1
    update_flatpak
    echo "Done with Fedora updates."
}

install_flatpak_updates() {
    if command -v flatpak &>/dev/null; then
        echo "Updating Flatpak packages..."
        flatpak update -y
        echo "Done with Flatpak updates."
    else
        echo "Flatpak is not installed."
    fi
}

case "$1" in
    -arch)    install_arch_updates ;;
    -ubuntu)  install_ubuntu_updates ;;
    -fedora)  install_fedora_updates ;;
    -flatpak) install_flatpak_updates ;;
    *)        echo "Usage: $0 {-arch|-ubuntu|-fedora|-flatpak}" ;;
esac

echo ""
read -n 1 -s -r -p "Press any key to exit..."