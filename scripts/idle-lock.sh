#!/usr/bin/env bash
set -euo pipefail

if pgrep -x swayidle >/dev/null 2>&1; then
    exit 0
fi

exec swayidle -w \
    timeout 300 '/home/alejandro/sistema/scripts/bloquear-pantalla.sh' \
    timeout 360 'niri msg action power-off-monitors' \
    resume 'niri msg action power-on-monitors' \
    lock '/home/alejandro/sistema/scripts/bloquear-pantalla.sh' \
    before-sleep '/home/alejandro/sistema/scripts/bloquear-pantalla.sh'
