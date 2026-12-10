#!/usr/bin/env bash
# Keyboard RGB synced with the active theme (ThemeManager / theme.state).
# On battery the backlight stays off: switching themes never forces it on.
# The theme->color mapping lives here and nowhere else.

RGB_SCRIPT="/opt/turbo-fan/facer_rgb.py"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
HERE="$(cd "$(dirname "$0")" && pwd)"

"$HERE/is-ac.sh" || exit 0
[ -x "$RGB_SCRIPT" ] || exit 0

THEME="mono"
[ -f "$CFG/hypr/theme.state" ] && THEME="$(cat "$CFG/hypr/theme.state")"

case "$THEME" in
    blue) R=106 G=179 B=224 ;;   # #6AB3E0, sky highlight of blue.jpeg
    *)    R=255 G=255 B=255 ;;   # mono stays white
esac

exec "$RGB_SCRIPT" -m 6 -b 100 -cR "$R" -cG "$G" -cB "$B"
