#!/usr/bin/env bash
# Ferramentas de desenvolvimento opcionais, apenas dos repositorios Debian.
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

if (( EUID == 0 )); then
    echo "Execute com seu usuario normal." >&2
    exit 1
fi
if [[ ! -r /etc/os-release ]]; then
    echo "Nao foi possivel identificar o sistema." >&2
    exit 1
fi
# shellcheck disable=SC1091
. /etc/os-release
[[ "${ID:-}" == debian ]] || { echo "Suportado apenas no Debian." >&2; exit 1; }

sudo apt-get update
packages=(git gh curl wget gpg apt-transport-https build-essential python3 python3-pip pipx nodejs npm btop tree jq)
# fastfetch existe no Debian 13, mas nao no Debian 12 oficial.
if apt-cache show fastfetch >/dev/null 2>&1; then
    packages+=(fastfetch)
fi
sudo apt-get install -y --no-install-recommends "${packages[@]}"

# Repositorio oficial da Microsoft para o VS Code (instrucoes de code.visualstudio.com).
if [[ ! -e /etc/apt/sources.list.d/vscode.sources ]]; then
    curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor \
        | sudo install -D -o root -g root -m 644 /dev/stdin /usr/share/keyrings/microsoft.gpg
    sudo tee /etc/apt/sources.list.d/vscode.sources >/dev/null <<'SRC'
Types: deb
URIs: https://packages.microsoft.com/repos/code
Suites: stable
Components: main
Architectures: amd64,arm64,armhf
Signed-By: /usr/share/keyrings/microsoft.gpg
SRC
    sudo apt-get update
fi
sudo apt-get install -y code

# Modelos de configuracao, sem sobrescrever os existentes.
mkdir -p "$HOME/.config/Code/User"
for file in settings.json keybindings.json; do
    if [[ ! -e "$HOME/.config/Code/User/$file" ]]; then
        cp -- "$ROOT/User/$file" "$HOME/.config/Code/User/$file"
    fi
done

echo "Ferramentas de desenvolvimento e VS Code instalados."
echo "Depois, com acesso ao GitHub, rode: ./scripts/post-install.sh"
