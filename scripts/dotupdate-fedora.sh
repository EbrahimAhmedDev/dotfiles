#!/usr/bin/env bash
# Unified update for Fedora: dnf repos + Flatpak + cache cleanup.
# Fedora port of scripts/dotupdate.sh (no checkupdates / yay / paccache / pacdiff).
# Run from a terminal: dotupdate (or from the control menu SUPER+CTRL+S)

echo "🔄 Unified Update (Fedora)"
echo "══════════════════════════"
echo
echo "⏳ Checking for updates..."

dnf_list=$(dnf -q check-update 2>/dev/null || true)
repos=$(printf '%s\n' "$dnf_list" \
    | awk 'NF >= 3 && $1 !~ /^(Obsoleting|Security|Last|Loaded|Loading)/ { n++ } END { print n + 0 }')

flatpak_count=0
if command -v flatpak >/dev/null 2>&1; then
    flatpak_count=$(flatpak remote-ls --updates --columns=application 2>/dev/null | wc -l)
fi

total=$((repos + flatpak_count))

if [ "$total" -eq 0 ]; then
    echo "✅ No updates available — system is fully up to date."
    notify-send "Update" "No updates available ✓"
    read -rsn1 -p "Press any key to close..."
    exit 0
fi

echo "📦 Available: $repos RPM packages + $flatpak_count Flatpak apps ($total total)"
echo "────────────────────────────"
printf '%s\n' "$dnf_list" | awk 'NF >= 3 && $1 !~ /^(Obsoleting|Security|Last|Loaded|Loading)/' | head -20
[ "$flatpak_count" -gt 0 ] && echo "... + $flatpak_count Flatpak update(s)"
echo "────────────────────────────"
echo
read -rp "Run the full update? [y/N] " answer
case "$answer" in [yY]*) ;; *) echo "Cancelled."; exit 0 ;; esac

if sudo dnf -y upgrade --refresh; then
    echo
    echo "🧹 Cleaning the dnf package cache..."
    sudo dnf -y clean packages || true
    if [ "$flatpak_count" -gt 0 ]; then
        echo
        echo "📦 Updating Flatpaks..."
        flatpak update -y || true
    fi
    notify-send "Update" "Finished successfully ✓"
    echo "✅ Update finished."
else
    notify-send -u critical "Update" "Update failed ✗ (check the errors above)"
    echo "❌ Update failed — check the errors above."
fi

# .rpmnew / .rpmsave files: config files that need manual review after updates
rpmnew=$(find /etc -name '*.rpmnew' -o -name '*.rpmsave' 2>/dev/null | wc -l)
if [ "$rpmnew" -gt 0 ]; then
    echo
    echo "⚠️  $rpmnew config file(s) need review (.rpmnew/.rpmsave)."
    if command -v rpmconf >/dev/null 2>&1; then
        echo "    Run: sudo rpmconf -a"
    else
        echo "    Install rpmconf, then run: sudo rpmconf -a"
        echo "    (sudo dnf install rpmconf)"
    fi
    notify-send -u critical "Update" "$rpmnew config file(s) need review — run: sudo rpmconf -a"
fi

read -rsn1 -p "Press any key to close..."
