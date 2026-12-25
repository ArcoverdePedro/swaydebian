#!/bin/sh
# Captura a tela (ou uma area, com o argumento "area"): salva e copia.
set -eu
dir="$(xdg-user-dir PICTURES 2>/dev/null || true)"
if [ -z "$dir" ] || [ "$dir" = "$HOME" ]; then dir="$HOME/Pictures"; fi
dir="$dir/Screenshots"
mkdir -p "$dir"
file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"

if [ "${1:-}" = area ]; then
    region="$(slurp)" || exit 0  # Esc cancela
    grim -g "$region" "$file"
else
    grim "$file"
fi
wl-copy -t image/png < "$file"
notify-send "Screenshot saved and copied" "$file" 2>/dev/null || true
