# swaydebian: NVIDIA antiga com nouveau desenha pela CPU (evita travamentos).
# Instalado em /etc/profile.d por scripts/setup-gpu.sh; vale tambem para quem
# abre o Sway direto do TTY. Ignorado se houver uma placa com outro driver.
swaydebian_nouveau=0
for swaydebian_drv in /sys/class/drm/card[0-9]*/device/driver; do
    [ -e "$swaydebian_drv" ] || continue
    if [ "$(basename "$(readlink -f "$swaydebian_drv")")" = nouveau ]; then
        swaydebian_nouveau=1
    else
        swaydebian_nouveau=0
        break
    fi
done
if [ "$swaydebian_nouveau" = 1 ]; then
    export WLR_RENDERER="${WLR_RENDERER:-pixman}"
    export LIBGL_ALWAYS_SOFTWARE="${LIBGL_ALWAYS_SOFTWARE:-1}"
fi
unset swaydebian_nouveau swaydebian_drv
