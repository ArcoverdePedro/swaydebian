#!/usr/bin/env bash
# Tela de login (LightDM) e sessao Sway com protecao contra travamentos.
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/session"

if (( EUID == 0 )); then
    echo "Execute com seu usuario normal, sem sudo na frente." >&2
    exit 1
fi

# A sessao e util com qualquer gerenciador de login.
sudo install -D -m 0755 -- "$SRC/swaydebian-session" /usr/local/bin/swaydebian-session
sudo install -D -m 0644 -- "$SRC/swaydebian.desktop" /usr/share/wayland-sessions/swaydebian.desktop

# Nao substitui GDM, SDDM etc. que ja estejam em uso.
current="$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null || true)"
if [[ -n "$current" && -e "$current" && "$(basename "$current")" != lightdm.service ]]; then
    echo "Ja existe um gerenciador de login: $(basename "$current" .service). Mantido."
    echo "Escolha nele a sessao 'Sway (swaydebian)'."
    exit 0
fi

sudo apt-get install -y --no-install-recommends \
    lightdm lightdm-gtk-greeter xserver-xorg-core xserver-xorg-input-libinput \
    adwaita-icon-theme fonts-dejavu-core

# /home pode ser privado; o papel de parede precisa ser legivel pelo LightDM.
sudo install -D -m 0644 -- "$ROOT/wallpaper/wallpaper.png" /usr/local/share/swaydebian/wallpaper.png
sudo install -D -m 0644 -- "$SRC/lightdm.conf" /etc/lightdm/lightdm.conf.d/90-swaydebian.conf
sudo install -D -m 0644 -- "$SRC/lightdm-gtk-greeter.conf" \
    /etc/xdg/lightdm/lightdm-gtk-greeter.conf.d/90-swaydebian.conf
sudo install -D -m 0644 -- "$SRC/xorg-nouveau.conf" /etc/X11/xorg.conf.d/20-swaydebian-nouveau.conf

# Apenas habilita: iniciar agora derrubaria a sessao em uso.
sudo systemctl enable lightdm.service
sudo systemctl set-default graphical.target

echo "Tela de login pronta. Ela aparece no proximo boot."
