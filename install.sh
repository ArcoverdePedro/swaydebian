#!/usr/bin/env bash
# Instalador unico do desktop Debian/Sway: pode ser executado de novo sem problemas.
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_HOME="$HOME/.config"
ONLY_CONFIG=0
SETUP_LOGIN=1
SETUP_GPU=1

usage() {
    cat <<'HELP'
Uso: ./install.sh [--config-only] [--no-login] [--no-gpu] [--help]

  (padrao)       Instala tudo: desktop, programas, VS Code e Claude Code
  --config-only  Aplica somente os arquivos de configuracao do usuario
  --no-login     Nao instala a tela de login (greetd)
  --no-gpu       Nao ajusta placas NVIDIA antigas (nouveau)
  --help         Mostra esta ajuda

Execute como usuario comum (com sudo), nunca como root.
Depois de reiniciar, rode ./post-install.sh (Git e GitHub).
HELP
}

for arg in "$@"; do
    case "$arg" in
        --config-only) ONLY_CONFIG=1 ;;
        --no-login) SETUP_LOGIN=0 ;;
        --no-gpu) SETUP_GPU=0 ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'Opcao desconhecida: %s\n' "$arg" >&2; usage >&2; exit 2 ;;
    esac
done

if (( EUID == 0 )); then
    echo "Execute com seu usuario normal, sem sudo na frente." >&2
    exit 1
fi

# Unica pergunta, feita antes de tudo. Nao se repete se ja houver resposta.
KB_LAYOUT=""
KB_VARIANT=""
ask_keyboard() {
    local sys_layout sys_variant choice
    if grep -qsE '^[[:space:]]*xkb_layout' "$CONFIG_HOME/sway/local.conf"; then return; fi
    [[ -t 0 ]] || return 0
    # shellcheck disable=SC1091
    sys_layout="$(. /etc/default/keyboard 2>/dev/null; echo "${XKBLAYOUT:-us}")"
    # shellcheck disable=SC1091
    sys_variant="$(. /etc/default/keyboard 2>/dev/null; echo "${XKBVARIANT:-}")"
    echo "Teclado:"
    echo "  1) O mesmo do Debian: $sys_layout${sys_variant:+ ($sys_variant)}"
    echo "  2) Brasileiro ABNT2"
    echo "  3) Americano"
    echo "  4) Americano internacional (com acentos)"
    while true; do
        read -rp "Escolha [1]: " choice
        case "${choice:-1}" in
            1) KB_LAYOUT="$sys_layout"; KB_VARIANT="$sys_variant" ;;
            2) KB_LAYOUT=br; KB_VARIANT=abnt2 ;;
            3) KB_LAYOUT=us ;;
            4) KB_LAYOUT=us; KB_VARIANT=intl ;;
            *) echo "Digite um numero de 1 a 4."; continue ;;
        esac
        break
    done
}
ask_keyboard

if (( ONLY_CONFIG == 0 )); then
    if [[ ! -r /etc/os-release ]]; then
        echo "Nao foi possivel identificar o sistema." >&2
        exit 1
    fi
    # shellcheck disable=SC1091
    . /etc/os-release
    if [[ "${ID:-}" != debian ]]; then
        echo "Instalacao de pacotes suportada somente no Debian 12/13." >&2
        exit 1
    fi
    command -v sudo >/dev/null || { echo "Instale/configure o sudo primeiro." >&2; exit 1; }
    sudo -v
    packages=(
        sway swaybg swayidle swaylock waybar wofi foot xwayland
        xdg-desktop-portal xdg-desktop-portal-wlr xdg-desktop-portal-gtk
        libglib2.0-bin # gsettings: modo escuro
        pipewire-audio wireplumber pavucontrol
        network-manager network-manager-gnome
        pcmanfm firefox-esr xdg-utils xdg-user-dirs
        grim slurp wl-clipboard brightnessctl
        mako-notifier lxpolkit dbus-user-session
        fonts-dejavu-core fonts-noto-color-emoji
        # PCManFM: pendrives, lixeira e programas simples para abrir arquivos
        gvfs udisks2 ristretto atril mpv xarchiver p7zip-full unzip zip unar
        # Capturas de tela com aviso; idioma; atualizacoes automaticas
        libnotify-bin locales unattended-upgrades
        # Impressoras
        cups cups-pk-helper system-config-printer avahi-daemon ipp-usb
        printer-driver-brlaser printer-driver-escpr printer-driver-foo2zjs
        printer-driver-gutenprint printer-driver-hpcups
        printer-driver-postscript-hp printer-driver-ptouch printer-driver-splix
        # Bluetooth
        bluez blueman libspa-0.2-bluetooth
    )
    sudo apt-get update
    # Firmware de Bluetooth/Wi-Fi: depende da versao e do non-free-firmware ativo.
    for pkg in firmware-realtek firmware-iwlwifi firmware-atheros firmware-mediatek; do
        if [[ -n "$(apt-cache madison "$pkg" 2>/dev/null)" ]]; then
            packages+=("$pkg")
        else
            echo "Aviso: $pkg nao esta nos repositorios ativos; ignorado." >&2
        fi
    done
    sudo apt-get install -y --no-install-recommends "${packages[@]}"
fi

# Sempre conserva a configuracao anterior antes de substitui-la.
backup_dir="$HOME/.local/share/swaydebian/backups/$(date +%Y%m%d-%H%M%S)-$$"
mkdir -p "$CONFIG_HOME"

for name in sway swaylock waybar wofi gtk-3.0; do
    src="$ROOT/$name"
    dst="$CONFIG_HOME/$name"
    [[ -d "$src" ]] || { echo "Diretorio ausente: $src" >&2; exit 1; }
    if [[ -e "$dst" || -L "$dst" ]]; then
        mkdir -p "$backup_dir"
        mv -- "$dst" "$backup_dir/$name"
    fi
    cp -R -- "$src" "$dst"
done

# local.conf e exclusivo de cada computador e sobrevive as atualizacoes.
if [[ -f "$backup_dir/sway/local.conf" ]]; then
    # Atalho identico a um dos modulos e descartado: repetido, o Sway abre um aviso de erro.
    awk 'FILENAME != ARGV[ARGC-1] { if (/^bind(sym|code) /) seen[$0]; next } !($0 in seen)' \
        "$CONFIG_HOME"/sway/config.d/*.conf "$backup_dir/sway/local.conf" \
        > "$CONFIG_HOME/sway/local.conf"
else
    cp -- "$ROOT/sway/local.conf.example" "$CONFIG_HOME/sway/local.conf"
fi

if [[ -n "$KB_LAYOUT" ]]; then
    {
        printf '\n# Teclado escolhido na instalacao.\ninput type:keyboard {\n'
        printf '    xkb_layout "%s"\n' "$KB_LAYOUT"
        [[ -z "$KB_VARIANT" ]] || printf '    xkb_variant "%s"\n' "$KB_VARIANT"
        printf '}\n'
    } >> "$CONFIG_HOME/sway/local.conf"
fi

install -m 0644 -- "$ROOT/wallpaper/wallpaper.png" "$CONFIG_HOME/sway/wallpaper.png"
mkdir -p "$HOME/Pictures" "$HOME/Downloads" "$HOME/Documents"
if command -v xdg-user-dirs-update >/dev/null 2>&1; then
    LC_ALL=C.UTF-8 xdg-user-dirs-update
fi

if command -v sway >/dev/null 2>&1; then
    echo "Validando configuracao do Sway (sem depender de GPU/TTY)..."
    runtime_dir="$(mktemp -d)"
    chmod 700 "$runtime_dir"
    if ! XDG_RUNTIME_DIR="$runtime_dir" WLR_BACKENDS=headless \
        WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 \
        sway -C -c "$CONFIG_HOME/sway/config"; then
        rmdir "$runtime_dir" 2>/dev/null || true
        echo "Falha de validacao. Restaure o backup se necessario: $backup_dir" >&2
        exit 1
    fi
    rmdir "$runtime_dir" 2>/dev/null || true
fi

if (( ONLY_CONFIG == 0 )); then
    "$ROOT/scripts/setup-system.sh"
fi

if (( ONLY_CONFIG == 0 && SETUP_GPU == 1 )); then
    "$ROOT/scripts/setup-gpu.sh"
fi

if (( ONLY_CONFIG == 0 && SETUP_LOGIN == 1 )); then
    "$ROOT/scripts/setup-login.sh"
fi

# Por ultimo: usa sites externos, e uma falha aqui nao pode impedir o desktop.
dev_ok=1
if (( ONLY_CONFIG == 0 )); then
    "$ROOT/scripts/install-dev.sh" || dev_ok=0
fi

echo
echo "Configuracao instalada em $CONFIG_HOME"
if [[ -d "$backup_dir" ]]; then
    echo "Backup anterior em $backup_dir"
fi
if (( ONLY_CONFIG == 0 && SETUP_LOGIN == 1 )); then
    echo "Reinicie para entrar pela tela de login."
else
    echo "Entre na sessao Sway pelo gerenciador de login ou, em um TTY: sway"
fi
echo "Nada foi reiniciado automaticamente."
if (( ONLY_CONFIG == 0 )); then
    echo "Depois de reiniciar, rode: ./post-install.sh"
fi
if (( dev_ok == 0 )); then
    echo "ATENCAO: VS Code, Claude Code ou outra ferramenta falhou (veja acima)." >&2
    echo "O desktop esta pronto; para tentar de novo: ./scripts/install-dev.sh" >&2
    exit 1
fi
