#!/usr/bin/env bash
# Reune pistas de travamentos dos ultimos boots. Somente leitura.
# Uso: ./scripts/diagnostico.sh [quantidade de boots]   (padrao: 4)
set -Eeuo pipefail
BOOTS="${1:-4}"
[[ "$BOOTS" =~ ^[1-9][0-9]*$ ]] || { echo "Quantidade invalida: $BOOTS" >&2; exit 2; }
PATTERN='nouveau|drm|hung|lockup|stall|oops|panic|BUG:|call trace|mce:|machine check|hardware error|out of memory|oom-kill|i/o error|ata[0-9.]+: .*(error|failed|reset)|thermal|throttl'

sudo -v
echo "== Placa de video =="
for driver in /sys/class/drm/card[0-9]*/device/driver; do
    [[ -e "$driver" ]] && basename "$(readlink -f "$driver")"
done | sort -u
echo
echo "== Historico (crash = desligamento abrupto) =="
last -x -n 20 || true
for (( i = 0; i < BOOTS; i++ )); do
    echo
    echo "== Boot -$i: avisos do kernel =="
    sudo journalctl -q -k -b "-$i" -p warning --no-pager 2>/dev/null \
        | { grep -Ei "$PATTERN" || echo "(nada relevante)"; } | tail -n 40
    echo "-- ultimas linhas do kernel --"
    sudo journalctl -q -k -b "-$i" --no-pager 2>/dev/null | tail -n 10 || true
done
