#!/usr/bin/env bash
# ============================================================
# power-menu.sh — Menú de energía para Waybar + Sway/Niri
# Genera ~/.config/wlogout/{layout,style.css} (Catppuccin Mocha)
# y lanza wlogout. Fallback con wofi si wlogout no existe.
#
# El layout se regenera SOLO si la acción de cerrar sesión no corresponde a
# la sesión actual, de modo que el archivo alterna entre "swaymsg exit" y
# "niri msg action quit --skip-confirmation" según dónde se lance el menú.
# El estilo nunca se toca si ya existe.
#
# Uso:  ./power-menu.sh          (lanza el menú)
#       ./power-menu.sh --reset  (regenera layout y estilo)
# ============================================================
set -euo pipefail

XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
WLOGOUT_DIR="$XDG_CONFIG_HOME/wlogout"
LAYOUT="$WLOGOUT_DIR/layout"
STYLE="$WLOGOUT_DIR/style.css"

# ---------- Sesión actual ----------
# NIRI_SOCKET lo exporta niri-session; SWAYSOCK, sway. Si no se detecta
# ninguna, se asume Sway (comportamiento histórico del script).
if [[ -n "${NIRI_SOCKET:-}" ]]; then
    SESSION="niri"
    LOGOUT_CMD="niri msg action quit --skip-confirmation"
elif [[ -n "${SWAYSOCK:-}" ]]; then
    SESSION="sway"
    LOGOUT_CMD="swaymsg exit"
else
    SESSION="sway (sin socket en el entorno)"
    LOGOUT_CMD="swaymsg exit"
fi

mkdir -p "$WLOGOUT_DIR"

# ---------- Layout (formato oficial de wlogout) ----------
# El heredoc va SIN comillas para poder interpolar $LOGOUT_CMD; el resto del
# contenido no tiene ningún $ ni acento grave, así que se escribe literal.
write_layout() {
    cat > "$LAYOUT" <<EOF
{
    "label" : "lock",
    "action" : "/home/alejandro/sistema/scripts/bloquear-pantalla.sh",
    "text" : "Bloquear",
    "keybind" : "l"
}
{
    "label" : "suspend",
    "action" : "/home/alejandro/sistema/scripts/bloquear-pantalla.sh & sleep 1; systemctl suspend",
    "text" : "Suspender",
    "keybind" : "u"
}
{
    "label" : "hibernate",
    "action" : "/home/alejandro/sistema/scripts/bloquear-pantalla.sh & sleep 1; systemctl hibernate",
    "text" : "Hibernar",
    "keybind" : "h"
}
{
    "label" : "logout",
    "action" : "$LOGOUT_CMD",
    "text" : "Cerrar sesión",
    "keybind" : "e"
}
{
    "label" : "reboot",
    "action" : "systemctl reboot",
    "text" : "Reiniciar",
    "keybind" : "r"
}
{
    "label" : "shutdown",
    "action" : "systemctl poweroff",
    "text" : "Apagar",
    "keybind" : "s"
}
EOF
}

# ---------- Estilo wlogout (mismo vidrio que la barra) ----------
write_style() {
    cat > "$STYLE" <<'EOF'
/* wlogout · Catppuccin Mocha · compacto y sutil (GTK CSS) */
* {
    background-image: none;
    box-shadow: none;
    text-shadow: none;
}

/* Overlay mucho mas tenue: la capa sigue siendo fullscreen (wlogout es
   layer-shell), pero el oscurecimiento es casi imperceptible. */
window {
    background-color: rgba(17, 17, 27, 0.42);
}

/* Stack sin "Noto Color Emoji": esa fuente bitmap hacia que Pango
   renderizara los digitos de las etiquetas lavados. */
button {
    background-color: rgba(49, 50, 68, 0.80);
    color: #cdd6f4;
    border: 1px solid rgba(203, 166, 247, 0.25);
    border-radius: 16px;
    margin: 8px;
    padding: 6px 10px;
    min-width: 64px;
    min-height: 64px;
    font-family: "JetBrains Mono", "Symbols Nerd Font Mono", sans-serif;
    font-size: 12px;
    font-weight: bold;
    background-repeat: no-repeat;
    background-position: center top;
    background-size: 32px;
    transition: all 0.2s ease;
}

/* Feedback claro al pasar el ratón y al pulsar */
button:hover,
button:focus {
    background-color: rgba(203, 166, 247, 0.30);
    border-color: rgba(203, 166, 247, 0.90);
    color: #cba6f7;
    outline-style: none;
    box-shadow: 0 0 14px rgba(203, 166, 247, 0.40);
}

button:active {
    background-color: rgba(180, 190, 254, 0.42);
    border-color: #b4befe;
    color: #ffffff;
    box-shadow: inset 0 2px 8px rgba(0, 0, 0, 0.45);
}

#lock {
    background-image: image(url("/usr/share/wlogout/icons/lock.png"));
}
#suspend {
    background-image: image(url("/usr/share/wlogout/icons/suspend.png"));
}
#hibernate {
    background-image: image(url("/usr/share/wlogout/icons/hibernate.png"));
}
#logout {
    background-image: image(url("/usr/share/wlogout/icons/logout.png"));
}
#reboot {
    background-image: image(url("/usr/share/wlogout/icons/reboot.png"));
}
#shutdown {
    background-image: image(url("/usr/share/wlogout/icons/shutdown.png"));
    background-color: rgba(243, 139, 168, 0.25);
    border-color: rgba(243, 139, 168, 0.55);
    color: #f38ba8;
}
#shutdown:hover,
#shutdown:focus {
    background-color: rgba(243, 139, 168, 0.45);
    border-color: rgba(243, 139, 168, 0.95);
    color: #ffaaa8;
    box-shadow: 0 0 26px rgba(243, 139, 168, 0.50);
}
#shutdown:active {
    background-color: rgba(154, 61, 87, 0.80);
    color: #ffffff;
}
EOF
}

if [[ "${1:-}" == "--reset" ]]; then
    write_layout
    write_style
    echo "Layout y estilo de wlogout regenerados en $WLOGOUT_DIR (sesión: $SESSION)"
    exit 0
fi

# El layout solo se (re)escribe si falta o si la acción de cerrar sesión no
# corresponde a esta sesión. En Sway, el archivo actual ya contiene
# "swaymsg exit", así que queda byte a byte igual que ahora.
if [[ ! -f "$LAYOUT" ]] || ! grep -qF "$LOGOUT_CMD" "$LAYOUT"; then
    write_layout
fi
[[ -f "$STYLE" ]] || write_style

# ---------- Lanzamiento ----------
if command -v wlogout >/dev/null 2>&1; then
    # -b 6  -> 6 botones por fila (una sola fila con 6 entradas)
    # -c/-r  -> separacion horizontal/vertical entre botones (px)
    # -L/-R/-T/-B -> margenes del GRID de wlogout. Son la unica palanca real de
    #   tamano: wlogout fullscreen + hexpand/vexpand en cada boton, asi que los
    #   botones se estiran hasta llenar el area que dejan estos margenes.
    #   Los margenes NO pueden ser fijos: en un panel de 1366x768 los valores
    #   del portatil original (648/498) dejaban un area casi nula y el ultimo
    #   boton ("Apagar") quedaba fuera de pantalla. Se calculan sobre la
    #   resolucion real: 22% a cada lado y 39% arriba/abajo -> rejilla del
    #   56% x 22% de la pantalla, con botones de ~120x80 px en 1366x768.
    out_size="$(niri msg outputs 2>/dev/null | awk '/Logical size:/{print $3; exit}')"
    if [[ "$out_size" =~ ^([0-9]+)x([0-9]+)$ ]]; then
        scr_w="${BASH_REMATCH[1]}"
        scr_h="${BASH_REMATCH[2]}"
    else
        # Sway u otros compositores: valor generoso que funciona en 1080p y 768p
        scr_w=1366
        scr_h=768
    fi
    margin_x=$(( (scr_w * 22) / 100 ))
    margin_y=$(( (scr_h * 39) / 100 ))
    # -s -> muestra la tecla de cada boton junto a su etiqueta
    exec wlogout -l "$LAYOUT" -C "$STYLE" -s -b 6 -c 20 -r 20 \
        -L "$margin_x" -R "$margin_x" -T "$margin_y" -B "$margin_y"
fi

# ---------- Fallback: wofi ----------
if command -v wofi >/dev/null 2>&1; then
    choice="$(printf '%s\n' \
        "Bloquear" "Suspender" "Hibernar" "Cerrar sesión" "Reiniciar" "Apagar" \
        | wofi --dmenu --prompt "Energía" --style ~/.config/wlogout/wofi.css 2>/dev/null \
        || wofi --dmenu --prompt "Energía")"
    case "$choice" in
        "Bloquear")       /home/alejandro/sistema/scripts/bloquear-pantalla.sh ;;
        "Suspender")      /home/alejandro/sistema/scripts/bloquear-pantalla.sh & sleep 1; systemctl suspend ;;
        "Hibernar")       /home/alejandro/sistema/scripts/bloquear-pantalla.sh & sleep 1; systemctl hibernate ;;
        "Cerrar sesión")  $LOGOUT_CMD ;;
        "Reiniciar")      systemctl reboot ;;
        "Apagar")         systemctl poweroff ;;
        *) exit 0 ;;
    esac
    exit 0
fi

echo "No se encontró wlogout ni wofi." >&2
exit 1
