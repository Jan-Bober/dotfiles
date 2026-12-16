#!/usr/bin/env bash
# Hooks run after every `theme set` when they are executable (chmod +x).
# Environment: THEME_NAME, THEME_SLUG, THEME_VARIANT and THEME_<COLOR> for every color,
# e.g. THEME_BG, THEME_FG, THEME_ACCENT, THEME_BASE08, THEME_ANSI1 (all "#rrggbb").
#
# Examples:
#   pkill -USR2 waybar                          # waybar hot-reloads its CSS on SIGUSR2
#   makoctl reload                              # mako
#   swaymsg reload / hyprctl reload             # compositors
#   [[ $THEME_VARIANT == dark ]] && ... || ...  # e.g. pick a matching wallpaper
exit 0
