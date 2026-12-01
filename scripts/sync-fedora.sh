#!/usr/bin/env bash
# Fedora port of scripts/sync.sh.
# Run before moving to a new machine: refreshes package lists and the system
# files we manage. KDE files and SDDM are intentionally not collected; Fedora
# uses plasmalogin and the KDE session stays unmanaged.
set -eu
dot="$HOME/dotfiles"
mkdir -p "$dot"/{packages,copied,system/udev,system/tmpfiles.d}

dnf repoquery --userinstalled --qf '%{name}\n' 2>/dev/null | sort -u \
    > "$dot/packages/fedora-installed.txt"
if command -v flatpak >/dev/null 2>&1; then
    flatpak list --app --columns=application 2>/dev/null | sort -u \
        > "$dot/packages/flatpak-apps.txt"
fi

[ -f /etc/udev/rules.d/99-audio-mute-leds.rules ] && \
    cp -a /etc/udev/rules.d/99-audio-mute-leds.rules "$dot/system/udev/"
[ -f /etc/tmpfiles.d/thinkpad-leds.conf ] && \
    cp -a /etc/tmpfiles.d/thinkpad-leds.conf "$dot/system/tmpfiles.d/"

echo "sync done"
du -sh "$dot"
