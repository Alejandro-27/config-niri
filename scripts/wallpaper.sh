#!/usr/bin/env bash
set -euo pipefail

CONFIG="$HOME/.config/niri/wallpaper"
WALL_DIR="$HOME/Pictures/Wallpapers"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/niri-wallpapers"

SWAYBG="$(command -v swaybg 2>/dev/null || true)"
if [ -z "$SWAYBG" ] && [ -x "$HOME/.local/bin/swaybg" ]; then
    SWAYBG="$HOME/.local/bin/swaybg"
fi

mapfile -t WALLS < <(find -L "$WALL_DIR" -maxdepth 1 -type f \
    \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \
       -o -iname '*.avif' -o -iname '*.jxl' -o -iname '*.heic' \
       -o -iname '*.tif' -o -iname '*.tiff' \) 2>/dev/null | sort)

current=""
if [ -f "$CONFIG" ]; then
    current="$(cat "$CONFIG")"
fi

case "${1:-}" in
    next)
        if [ "${#WALLS[@]}" -eq 0 ]; then
            notify-send "Fondo de pantalla" "Añade imágenes a ~/Pictures/Wallpapers" 2>/dev/null || true
            exit 1
        fi
        if [ -z "$current" ] || [ ! -f "$current" ]; then
            current="${WALLS[0]}"
        else
            for i in "${!WALLS[@]}"; do
                if [ "${WALLS[$i]}" = "$current" ]; then
                    current="${WALLS[$(((i + 1) % ${#WALLS[@]}))]}"
                    break
                fi
            done
        fi
        ;;
    "")
        if [ -z "$current" ] || [ ! -f "$current" ]; then
            rm -f "$CONFIG"
            pkill -x swaybg 2>/dev/null || true
            exit 0
        fi
        ;;
    *)
        current="$1"
        ;;
esac

if [ ! -f "$current" ]; then
    notify-send "Fondo de pantalla" "No existe: $current" 2>/dev/null || true
    exit 1
fi

if [ -z "$SWAYBG" ]; then
    notify-send "Fondo de pantalla" "Instala swaybg: sudo apt install swaybg" 2>/dev/null || true
    exit 1
fi

# Resolución física del monitor: swaybg renderiza a píxeles físicos.
OUT_W=1920
OUT_H=1080
if command -v niri >/dev/null 2>&1; then
    mode="$(niri msg outputs 2>/dev/null | awk '/Current mode:/{print $3; exit}')"
    if [[ "$mode" =~ ^([0-9]+)x([0-9]+)$ ]]; then
        OUT_W="${BASH_REMATCH[1]}"
        OUT_H="${BASH_REMATCH[2]}"
    fi
fi

# Preescala una sola vez con Lanczos a la resolución exacta y cachea el PNG.
# Así swaybg muestra la imagen 1:1 en vez de reducirla con bilineal.
render="$current"
if command -v python3 >/dev/null 2>&1 && python3 -c 'import PIL' 2>/dev/null; then
    mkdir -p "$CACHE_DIR"
    key="$(printf '%s' "$current" | sha1sum | cut -c1-16)-${OUT_W}x${OUT_H}.png"
    cache="$CACHE_DIR/$key"

    if [ -s "$cache" ] && [ "$cache" -nt "$current" ]; then
        render="$cache"
    elif python3 - "$current" "$cache" "$OUT_W" "$OUT_H" <<'PY'
import sys
from PIL import Image, ImageOps

src, dst, w, h = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
img = ImageOps.exif_transpose(Image.open(src)).convert("RGB")
if img.size == (w, h):
    sys.exit(3)  # ya es 1:1, no hace falta cachear

scale = max(w / img.width, h / img.height)
img = img.resize(
    (max(1, round(img.width * scale)), max(1, round(img.height * scale))),
    Image.Resampling.LANCZOS,
)
left = (img.width - w) // 2
top = (img.height - h) // 2
img.crop((left, top, left + w, top + h)).save(dst, "PNG")
PY
    then
        render="$cache"
    else
        rm -f "$cache"
    fi
fi

printf '%s\n' "$current" > "$CONFIG"
pkill -x swaybg 2>/dev/null || true
exec "$SWAYBG" -i "$render" -m fill
