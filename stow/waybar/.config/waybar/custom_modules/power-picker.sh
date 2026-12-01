#!/usr/bin/env bash
# Power profile picker — choose performance / balanced / power-saver
# (used by the waybar battery click and the control menu)
#
# Fedora note: powerprofilesctl ships with power-profiles-daemon, which
# conflicts with tuned-ppd. tuned-ppd implements the same D-Bus API, so we
# talk to it directly with busctl instead.

IFACE="net.hadess.PowerProfiles"
OBJ="/net/hadess/PowerProfiles"

get_profile() {
    busctl get-property "$IFACE" "$OBJ" "$IFACE" ActiveProfile 2>/dev/null \
        | awk -F'"' '{print $2}'
}

set_profile() {
    busctl set-property "$IFACE" "$OBJ" "$IFACE" ActiveProfile s "$1" 2>/dev/null
}

command -v busctl >/dev/null 2>&1 || exit 1
current=$(get_profile)
current=${current:-balanced}

choice=$(printf '%s\n' performance balanced power-saver \
    | rofi -dmenu -i -p "Power Profile (now: $current)") || exit 0

case "$choice" in
    performance|balanced|power-saver)
        set_profile "$choice" && notify-send "Power Profile" "$choice ✓"
        ;;
esac
