#!/usr/bin/env bash
# Tela de login (greetd + wlgreet) e sessao Sway com protecao contra travamentos.
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT/session"
GREETER_DIR=/etc/greetd/swaydebian

if (( EUID == 0 )); then
    echo "Execute com seu usuario normal, sem sudo na frente." >&2
    exit 1
fi

# A sessao e util com qualquer gerenciador de login.
sudo install -D -m 0755 -- "$SRC/swaydebian-session" /usr/local/bin/swaydebian-session
sudo install -D -m 0644 -- "$SRC/swaydebian.desktop" /usr/share/wayland-sessions/swaydebian.desktop

# So substitui o LightDM que versoes antigas deste projeto configuraram.
# GDM, SDDM, ou um LightDM que ja era do usuario, continuam como estao.
current="$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null || true)"
[[ -n "$current" && -e "$current" ]] || current=""
current="$(basename "$current" .service)"
old_lightdm=0
if [[ "$current" == lightdm && -e /etc/lightdm/lightdm.conf.d/90-swaydebian.conf ]]; then
    old_lightdm=1
elif [[ -n "$current" && "$current" != greetd ]]; then
    echo "Ja existe um gerenciador de login: $current. Mantido."
    echo "Escolha nele a sessao 'Sway (swaydebian)'."
    exit 0
fi

# O Debian 12 tem o greetd, mas nao o wlgreet: la o login do greetd e em texto.
greeter=wlgreet
if [[ -z "$(apt-cache madison wlgreet 2>/dev/null)" ]]; then
    greeter=texto
    if (( old_lightdm )); then
        echo "O wlgreet nao esta nos repositorios desta versao do Debian."
        echo "A tela de login atual (LightDM) foi mantida."
        exit 0
    fi
fi

# O Sway recusa o driver proprietario da NVIDIA: a tela de login nao abriria.
if [[ "$greeter" == wlgreet ]] && grep -q '^nvidia ' /proc/modules; then
    echo "Driver proprietario da NVIDIA em uso: o Sway nao abre com ele." >&2
    echo "A tela de login nao foi alterada; veja 'Compatibilidade' no README." >&2
    exit 0
fi

# Teclado da tela de login: o do Sway do usuario ou, sem ele, o do Debian.
keyboard_config() {
    local settings="" local_conf="$HOME/.config/sway/local.conf"
    if [[ -r "$local_conf" ]]; then
        settings="$(awk '
            $1 == "input" {
                target = ($2 ~ /^"?(\*|type:keyboard)"?$/)
                if (target && $3 ~ /^xkb_/) { print $3, $4; target = 0 }
                next
            }
            $1 == "}" { target = 0 }
            target { print $1, $2 }
        ' "$local_conf")"
    fi
    if [[ "$settings" != *xkb_layout* && -r /etc/default/keyboard ]]; then
        # shellcheck disable=SC1091
        settings="$(. /etc/default/keyboard
            printf 'xkb_%s "%s"\n' layout "${XKBLAYOUT:-us}" \
                variant "${XKBVARIANT:-}" options "${XKBOPTIONS:-}")"
    fi
    echo "# Gerado por scripts/setup-login.sh; rode-o de novo se mudar o teclado."
    echo "input type:keyboard {"
    grep -E '^xkb_(layout|variant|options) "?[A-Za-z0-9_,:-]+"?$' <<< "$settings" \
        | sed 's/^/    /' || true
    echo "}"
}

if [[ "$greeter" == wlgreet ]]; then
    config="$SRC/greetd/config.toml"
    sudo apt-get install -y --no-install-recommends greetd wlgreet
    sudo install -d -o root -g root -m 0755 -- "$GREETER_DIR"
    sudo install -m 0644 -- "$SRC/greetd/sway-config" "$SRC/greetd/wlgreet.toml" "$GREETER_DIR/"
    keyboard_config | sudo tee "$GREETER_DIR/teclado.conf" >/dev/null
    sudo chmod 0644 "$GREETER_DIR/teclado.conf"

    # Confere antes de trocar o login: um erro aqui deixa o anterior ativo.
    runtime_dir="$(mktemp -d)"
    trap 'rm -rf -- "$runtime_dir"' EXIT
    if ! XDG_RUNTIME_DIR="$runtime_dir" WLR_BACKENDS=headless \
        WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 \
        sway -C -c "$GREETER_DIR/sway-config"; then
        echo "Configuracao invalida; o gerenciador de login nao foi trocado." >&2
        exit 1
    fi
else
    config="$SRC/greetd/config-texto.toml"
    echo "O wlgreet nao esta nos repositorios desta versao do Debian."
    echo "O login sera em texto (agreety, do proprio greetd)."
    sudo apt-get install -y --no-install-recommends greetd
fi

if ! cmp -s -- "$config" /etc/greetd/config.toml; then
    backup_dir="/var/backups/swaydebian/$(date +%Y%m%d-%H%M%S)-$$"
    sudo install -d -m 0700 -- "$backup_dir"
    sudo cp -p -- /etc/greetd/config.toml "$backup_dir/"
    echo "Copia do config.toml anterior em $backup_dir"
    sudo install -m 0644 -- "$config" /etc/greetd/config.toml
fi

if (( old_lightdm )); then
    # O pacote continua instalado, para permitir a volta (veja o README), mas
    # retido: ao ser atualizado, ele se tornaria o login padrao de novo.
    sudo systemctl disable lightdm.service
    sudo apt-mark hold lightdm
fi

# Apenas habilita: iniciar agora derrubaria a sessao em uso.
sudo systemctl enable --force greetd.service
sudo systemctl set-default graphical.target

echo "Tela de login pronta. Ela aparece no proximo boot."
