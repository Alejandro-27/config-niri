#!/bin/sh
# waybar-guard.sh: lanza waybar solo si no hay otra instancia viva.
# Evita los dobles arranques de waybar.service (graphical-session.target)
# y de los spawn/exec duplicados de los compositores.
# uso: waybar-guard.sh [-c CONFIG] [-s STYLE]

pgrep -x waybar >/dev/null 2>&1 && exit 0

exec /usr/bin/waybar "$@"
