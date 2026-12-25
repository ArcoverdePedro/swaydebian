#!/usr/bin/env bash
# Ferramentas de desenvolvimento, VS Code e Claude Code (chamado pelo install.sh).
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
packages=(git gh curl wget gpg apt-transport-https build-essential python3 python3-pip pipx nodejs npm btop tree jq
    gnome-keyring libpam-gnome-keyring)  # o VS Code guarda o login do GitHub no chaveiro
# fastfetch existe no Debian 13, mas nao no Debian 12 oficial.
if apt-cache show fastfetch >/dev/null 2>&1; then
    packages+=(fastfetch)
fi
sudo apt-get install -y --no-install-recommends "${packages[@]}"

# Repositorio oficial da Microsoft para o VS Code (instrucoes de code.visualstudio.com).
# -s e nao -e: um desligamento abrupto pode deixar esses arquivos vazios.
if [[ ! -s /etc/apt/sources.list.d/vscode.sources || ! -s /usr/share/keyrings/microsoft.gpg ]]; then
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
echo "code code/add-microsoft-repo boolean true" | sudo debconf-set-selections
sudo apt-get install -y code

# Modelos de configuracao, sem sobrescrever os existentes.
mkdir -p "$HOME/.config/Code/User"
for file in settings.json keybindings.json; do
    if [[ ! -e "$HOME/.config/Code/User/$file" ]]; then
        cp -- "$ROOT/User/$file" "$HOME/.config/Code/User/$file"
    fi
done

# No Sway o VS Code nao detecta o chaveiro sozinho e perderia o login do GitHub.
if [[ ! -e "$HOME/.vscode/argv.json" ]]; then
    mkdir -p "$HOME/.vscode"
    printf '{\n    "password-store": "gnome-libsecret"\n}\n' > "$HOME/.vscode/argv.json"
fi

# Claude Code: instalador oficial, na pasta do usuario; ele se atualiza sozinho.
if ! command -v claude >/dev/null 2>&1 && [[ ! -x "$HOME/.local/bin/claude" ]]; then
    installer="$(mktemp)"
    trap 'rm -f -- "$installer"' EXIT
    curl -fsSL https://claude.ai/install.sh -o "$installer"
    bash "$installer"
fi
if ! grep -qs '\.local/bin' "$HOME/.bashrc"; then
    # shellcheck disable=SC2016
    printf '\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$HOME/.bashrc"
fi

echo "Ferramentas de desenvolvimento, VS Code e Claude Code instalados."
