#!/usr/bin/env bash
# Bajar el brillo sin apagar la pantalla: brightnessctl admite un mínimo
# en valor crudo (-n), así que un "5%-" nunca deja el panel a 0.
set -euo pipefail

step="${1:-5%-}"
min="${2:-1}"

exec /usr/bin/brightnessctl set "$step" -n "$min"
