#!/usr/bin/env bash
# Evita travamentos em placas NVIDIA antigas, que dependem do nouveau:
# desliga a aceleracao 3D do driver e faz o Sway/aplicativos usarem a CPU.
# Em qualquer outra placa, nao altera nada.
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PCI_DIR="${SWAYDEBIAN_PCI_DIR:-/sys/bus/pci/devices}"  # trocado so em testes
MODPROBE_CONF=/etc/modprobe.d/nouveau-estabilidade.conf
PROFILE_CONF=/etc/profile.d/swaydebian-nouveau.sh

# O driver proprietario do Debian 12/13 atende da geracao Maxwell em diante,
# cujos IDs PCI comecam em 0x1340. Abaixo disso (ate Kepler), resta o nouveau.
FIRST_SUPPORTED=0x1340

usage() {
    cat <<'HELP'
Uso: ./scripts/setup-gpu.sh [--check | --revert | --help]

  (padrao)   Aplica a protecao se houver uma NVIDIA antiga com nouveau
  --check    So informa a deteccao (saida 0 = precisa da protecao, 1 = nao)
  --revert   Remove a protecao e reativa a aceleracao 3D
HELP
}

# Mostra os IDs das placas NVIDIA antigas que nao usam outro driver.
old_nvidia() {
    local dev vendor device class driver
    for dev in "$PCI_DIR"/*; do
        [[ -r "$dev/vendor" && -r "$dev/device" && -r "$dev/class" ]] || continue
        read -r vendor < "$dev/vendor"
        read -r device < "$dev/device"
        read -r class < "$dev/class"
        # 0x03xxxx = controlador de video.
        [[ "$vendor" == 0x10de && "$class" == 0x03* ]] || continue
        (( device < FIRST_SUPPORTED )) || continue
        driver=""
        if [[ -e "$dev/driver" ]]; then
            driver="$(basename "$(readlink -f "$dev/driver")")"
        fi
        # Driver proprietario legado ou vfio (maquina virtual): nao mexer.
        [[ -z "$driver" || "$driver" == nouveau ]] || continue
        printf '%s\n' "${vendor#0x}:${device#0x}"
    done
}

mode=apply
case "${1:-}" in
    "") ;;
    --check) mode=check ;;
    --revert) mode=revert ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Opcao desconhecida: %s\n' "$1" >&2; usage >&2; exit 2 ;;
esac

if [[ "$mode" == revert ]]; then
    sudo rm -f -- "$MODPROBE_CONF" "$PROFILE_CONF"
    sudo update-initramfs -u
    echo "Protecao removida. A aceleracao 3D volta no proximo boot."
    exit 0
fi

found="$(old_nvidia)"
if [[ -z "$found" ]]; then
    echo "Placa de video: nenhuma NVIDIA antiga com nouveau. Nada a ajustar."
    [[ "$mode" != check ]] || exit 1
    exit 0
fi
echo "Placa de video: NVIDIA antiga, depende do nouveau (${found//$'\n'/, })."
[[ "$mode" != check ]] || exit 0

sudo install -D -m 0644 -- "$ROOT/session/nouveau-profile.sh" "$PROFILE_CONF"
# Recriar o initramfs e lento; so quando o arquivo mudar.
if ! cmp -s -- "$ROOT/session/nouveau-modprobe.conf" "$MODPROBE_CONF"; then
    sudo install -D -m 0644 -- "$ROOT/session/nouveau-modprobe.conf" "$MODPROBE_CONF"
    sudo update-initramfs -u
fi
echo "Aceleracao 3D desligada para evitar travamentos. Vale no proximo boot."
echo "Para reverter: ./scripts/setup-gpu.sh --revert"
