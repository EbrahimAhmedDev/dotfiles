#!/usr/bin/env bash
# Fedora port of scripts/dotsync.sh.
# Run after installing anything new or tweaking configs.
# - refreshes the package / Flatpak lists
# - stows every NEW folder/file in ~/.config that you approve (default: no)
# - links stow packages that exist in the repo but not in ~/.config yet
# - commits and pushes everything
#
# Deliberately does NOT touch ~/.zshrc, GTK/fontconfig/xsettingsd, KDE or SDDM.
set -eu
dot="$HOME/dotfiles"
cfg="$HOME/.config"
stow="$dot/stow"
mkdir -p "$stow" "$dot/packages"

# packages we do not manage on Fedora
skip=(zsh gtk-3.0 gtk-4.0 fontconfig xsettingsd nwg-look nwg-displays
      kwinrc nmrs user-dirs.dirs system starship starship.toml)
in_skip() {
    local item
    for item in "${skip[@]}"; do
        [ "$item" = "$1" ] && return 0
    done
    return 1
}

link() { stow -d "$stow" -t "$HOME" "$1"; }

echo "== package lists"
dnf repoquery --userinstalled --qf '%{name}\n' 2>/dev/null | sort -u \
    > "$dot/packages/fedora-installed.txt"
if command -v flatpak >/dev/null 2>&1; then
    flatpak list --app --columns=application 2>/dev/null | sort -u \
        > "$dot/packages/flatpak-apps.txt"
fi

echo "== new configs (unmanaged items in ~/.config)"
shopt -s nullglob
for item in "$cfg"/*; do
    name="$(basename "$item")"
    [ -L "$item" ] && continue                  # already managed by stow
    [ -e "$stow/$name" ] && continue            # a stow package already exists
    in_skip "$name" && continue                # excluded on Fedora
    printf "stow '%s'? [y/N] " "$name"
    read -r ans
    [ "$ans" = "y" ] || continue
    if [ "$name" = "starship.toml" ]; then
        mkdir -p "$stow/starship/.config"
        mv "$item" "$stow/starship/.config/starship.toml"
        link starship
    else
        mkdir -p "$stow/$name/.config"
        mv "$item" "$stow/$name/.config/$name"
        link "$name"
    fi
    echo "linked: $name"
done

echo "== repo packages not linked yet"
for pkg in "$stow"/*/; do
    pkg="$(basename "$pkg")"
    in_skip "$pkg" && continue
    if [ ! -e "$cfg/$pkg" ]; then
        link "$pkg"
        echo "linked: $pkg"
    fi
done

echo "== git"
cd "$dot"
if [ -n "$(git status --porcelain)" ]; then
    git add -A
    git commit -m "dotsync $(date +%F %R)"
fi
git push

echo "done ✓"
