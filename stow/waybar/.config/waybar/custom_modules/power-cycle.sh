#!/usr/bin/env bash
# Cycle power profile: power-saver -> balanced -> performance -> power-saver.
# Fedora uses tuned-ppd, which exposes the PowerProfiles D-Bus API without
# powerprofilesctl (that tool belongs to power-profiles-daemon).

IFACE="net.hadess.PowerProfiles"
OBJ="/net/hadess/PowerProfiles"

get_profile() {
    busctl get-property "$IFACE" "$OBJ" "$IFACE" ActiveProfile 2>/dev/null \
        | awk -F'"' '{print $2}'
}

set_profile() {
    busctl set-property "$IFACE" "$OBJ" "$IFACE" ActiveProfile s "$1" 2>/dev/null
}

current=$(get_profile)
current=${current:-balanced}

case "$current" in
  "power-saver")
    next="balanced"
    label="Balanced ⚖️"
    ;;
  "balanced")
    next="performance"
    label="Performance 🚀"
    ;;
  "performance")
    next="power-saver"
    label="Power Saver 🔋"
    ;;
  *)
    next="balanced"
    label="Balanced ⚖️"
    ;;
esac

set_profile "$next"
notify-send -u low -t 2000 "Power Profile" "Switched to: $label"
pkill -RTMIN+8 waybar
