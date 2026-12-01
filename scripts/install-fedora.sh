#!/usr/bin/env bash
# Fedora 45+ installer for the Hyprland desktop.
#
# Fedora port of scripts/install.sh. Differences from the Arch installer:
#   * never deletes configs: existing files are moved to a timestamped backup
#   * uses dnf + COPR instead of pacman + AUR
#   * leaves the login manager alone (Fedora uses plasmalogin, not SDDM)
#   * KDE, GTK and fontconfig settings are not touched
#   * clipse is built from source, waypaper is installed with pipx
#
# Run it as your normal user from a terminal; it asks for sudo when needed.
set -eu

dot="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
stow_dir="$dot/stow"
home="$HOME"
backup="$home/dotfiles-backup-$(date +%Y%m%d-%H%M%S)"

say() { printf '\n== %s\n' "$*"; }

# Packages linked on Fedora. Deliberately excluded:
#   gtk-3.0, gtk-4.0, fontconfig, xsettingsd, nwg-look -> keep Fedora/KDE settings
#   kwinrc, nwg-displays, user-dirs.dirs               -> KDE-only / unavailable
#   zsh                                                -> existing ~/.zshrc is kept
#   starship                                           -> existing ~/.config/starship.toml is kept
packages=(
    hypr waybar rofi swaync wlogout wob mako clipse nmrs
    ghostty micro pavucontrol.ini qt6ct waypaper swayosd
)

say "checking sudo"
sudo -v

say "snapper snapshot (if configured)"
if command -v snapper >/dev/null 2>&1; then
    for cfg in root home; do
        if sudo snapper -c "$cfg" list >/dev/null 2>&1; then
            sudo snapper -c "$cfg" create --description "before-hyprland-fedora" \
                --userdata "reason=dotfiles-install" || true
        fi
    done
else
    echo "snapper not installed, skipping"
fi

say "enabling COPR repositories"
sudo dnf -y copr enable sdegler/hyprland
sudo dnf -y copr enable erikreider/swayosd

say "installing Fedora packages"
mapfile -t fedora_pkgs < <(grep -vE '^\s*(#|$)' "$dot/packages/fedora.txt")
sudo dnf -y install "${fedora_pkgs[@]}"

say "installing Hyprland stack from COPR"
mapfile -t hypr_pkgs < <(grep -vE '^\s*(#|$)' "$dot/packages/hyprland-copr.txt")
sudo dnf -y --setopt=install_weak_deps=False install "${hypr_pkgs[@]}"

say "bootstrapping pipx / waypaper"
export PATH="$home/.local/bin:$PATH"
if ! command -v waypaper >/dev/null 2>&1; then
    pipx install --system-site-packages waypaper
else
    pipx upgrade waypaper || true
fi

say "building clipse (clipboard history)"
if ! command -v clipse >/dev/null 2>&1; then
    sudo dnf -y install golang libX11-devel libXtst-devel libXinerama-devel \
        libXrandr-devel libXcursor-devel libXi-devel libxkbcommon-devel
    tmp="$(mktemp -d)"
    git clone --depth 1 --branch v1.2.1 https://github.com/savedra1/clipse "$tmp/clipse"
    (cd "$tmp/clipse" && go build -o clipse .)
    install -Dm755 "$tmp/clipse/clipse" "$home/.local/bin/clipse"
    rm -rf "$tmp"
fi

say "nmrs-gui (NetworkManager app)"
if ! command -v nmrs-gui >/dev/null 2>&1; then
    tmp="$(mktemp -d)"
    curl -fsSL -o "$tmp/nmrs-gui.rpm" \
        https://github.com/freedesktop-rs/nmrs-gui/releases/download/v2.3.0/nmrs-gui-2.3.0-1.x86_64.rpm
    sudo dnf -y --nogpgcheck install "$tmp/nmrs-gui.rpm"
    rm -rf "$tmp"
fi

say "Bibata cursor"
if [ ! -d "$home/.local/share/icons/Bibata-Modern-Ice" ]; then
    tmp="$(mktemp -d)"
    curl -fsSL -o "$tmp/bibata.tar.xz" \
        https://github.com/ful1e5/Bibata_Cursor/releases/download/v2.0.7/Bibata-Modern-Ice.tar.xz
    mkdir -p "$home/.local/share/icons"
    tar -xf "$tmp/bibata.tar.xz" -C "$home/.local/share/icons"
    rm -rf "$tmp"
fi

say "default wallpaper"
mkdir -p "$home/Pictures/wallpapers"
[ -f "$home/Pictures/wallpapers/pixel-terminal.png" ] || \
    cp "$dot/themes/pixel-terminal/wallpaper.png" "$home/Pictures/wallpapers/pixel-terminal.png"

say "Spotify (Flatpak, optional)"
if command -v flatpak >/dev/null 2>&1; then
    flatpak install -y flathub com.spotify.Client || \
        echo "Spotify install skipped (flathub remote missing?)"
fi

say "system rules (udev + tmpfiles)"
sudo install -m644 "$dot"/system/udev/*.rules /etc/udev/rules.d/
if [ -d "$dot/system/tmpfiles.d" ]; then
    sudo install -m644 "$dot"/system/tmpfiles.d/*.conf /etc/tmpfiles.d/
fi
sudo udevadm control --reload-rules
sudo udevadm trigger --subsystem-match=leds || true
sudo systemd-tmpfiles --create /etc/tmpfiles.d/thinkpad-leds.conf || true
sudo usermod -aG video "$USER"

say "linking configs (backup: $backup)"
for name in "${packages[@]}"; do
    pkg="$stow_dir/$name"
    [ -d "$pkg" ] || { echo "missing package: $name"; continue; }

    # move conflicting ~/.config entries aside instead of deleting them
    for item in "$pkg"/.config/*; do
        [ -e "$item" ] || continue
        target="$home/.config/$(basename "$item")"
        if [ -e "$target" ] && [ ! -L "$target" ]; then
            mkdir -p "$backup/.config"
            mv "$target" "$backup/.config/"
        fi
    done

    # same for home-level dotfiles (never the ~/.config directory itself)
    for item in "$pkg"/.[!.]*; do
        [ -e "$item" ] || continue
        [ "$(basename "$item")" = ".config" ] && continue
        [ -f "$item" ] || [ -L "$item" ] || continue
        target="$home/$(basename "$item")"
        if [ -e "$target" ] && [ ! -L "$target" ]; then
            mv "$target" "$backup/"
        fi
    done

    stow -d "$stow_dir" -t "$home" "$name"
done

say "done"
echo "Configs linked. Backups (if any) are in: $backup"
echo "Log out and pick Hyprland in the login screen."
