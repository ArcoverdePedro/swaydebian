#!/usr/bin/env bash
# Ajustes do sistema (chamado pelo install.sh): idioma, atualizacoes
# automaticas, impressao e programas padrao.
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

if (( EUID == 0 )); then
    echo "Execute com seu usuario normal, sem sudo na frente." >&2
    exit 1
fi

# Sistema sempre em ingles.
if [[ "$(locale -a)" != *en_US.utf8* ]]; then
    sudo sed -i 's/^# *\(en_US.UTF-8 UTF-8\)/\1/' /etc/locale.gen
    sudo locale-gen
fi
sudo update-locale LANG=en_US.UTF-8 LANGUAGE=en_US:en

# Atualizacoes automaticas do Debian, sem reiniciar o computador.
sudo tee /etc/apt/apt.conf.d/52swaydebian >/dev/null <<'CONF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
Unattended-Upgrade::Automatic-Reboot "false";
CONF

# Permite adicionar e gerenciar impressoras.
sudo usermod -aG lpadmin "$(id -un)"

# Padrao do sistema: as escolhas em ~/.config/mimeapps.list tem prioridade.
sudo install -D -m 0644 -- "$ROOT/session/mimeapps.list" /etc/xdg/mimeapps.list
