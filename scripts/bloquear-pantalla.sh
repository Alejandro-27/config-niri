#!/usr/bin/env bash
set -euo pipefail

if command -v gtklock >/dev/null 2>&1; then
    exec gtklock -d
fi

if command -v swaylock >/dev/null 2>&1; then
    exec swaylock -f -c 1e1e2e
fi

notify-send "Bloqueo no disponible" "Instala gtklock: sudo apt install gtklock" 2>/dev/null || true
exit 1
