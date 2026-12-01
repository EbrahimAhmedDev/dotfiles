-- Use Qt6ct, not Plasma integration, so Qt apps follow theme-generator palettes.
-- Make tools installed under ~/.local/bin (clipse, waypaper, starship) visible
-- to everything started by Hyprland. Display managers do not add it to PATH.
hl.env("PATH", os.getenv("HOME") .. "/.local/bin:" .. (os.getenv("PATH") or "/usr/local/bin:/usr/bin:/bin"))
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("XCURSOR_SIZE", "24")
hl.env("XCURSOR_THEME", "Bibata-Modern-Ice")
hl.env("XDG_DATA_DIRS",
    "/usr/local/share:/usr/share:/var/lib/flatpak/exports/share:" ..
    os.getenv("HOME") .. "/.local/share/flatpak/exports/share") -- for flatpak apps
