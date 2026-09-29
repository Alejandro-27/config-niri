#!/usr/bin/env bash
# ============================================================
# screenrecord.sh — Grabar la pantalla con un atajo (niri / wlroots)
#
# El mismo atajo alterna: si no hay nada grabando, empieza; si ya hay,
# detiene. Así no hace falta acordarse de dos teclas distintas.
#
# Requiere wf-recorder (sudo apt install wf-recorder). grim + slurp, que es
# lo que hace la selección de la región, ya vienen con el sistema.
#
# Uso:  ./screenrecord.sh region   # selecciona la zona con slurp y graba
#       ./screenrecord.sh full     # graba la pantalla completa
#       ./screenrecord.sh stop     # detiene la grabación en curso
#
# Ajustes (envío por variable de entorno si quieres cambiarlos):
#   SCREENREC_DIR    dónde guardar   (por defecto ~/Vídeos/capturas)
#   SCREENREC_AUDIO  1 = con audio, 0 = solo vídeo   (por defecto 1)
#   SCREENREC_FPS    fotogramas por segundo          (por defecto 30)
# ============================================================
set -uo pipefail

DIR="${SCREENREC_DIR:-$HOME/Vídeos/capturas}"
AUDIO="${SCREENREC_AUDIO:-1}"
FPS="${SCREENREC_FPS:-30}"
CODEC="${SCREENREC_CODEC:-h264}"
REC="wf-recorder"
STATE="${XDG_RUNTIME_DIR:-/tmp}/screenrecord-ultimo"

# Mako es el demonio de notificaciones, pero notify-send no viene instalado en
# este equipo, así que se avisa con zenity, que habla el mismo protocolo.
aviso() {
    zenity --notification --text "$1" >/dev/null 2>&1 &
    disown 2>/dev/null || true
}

grabando() { pgrep -x "$REC" >/dev/null 2>&1; }

# ---------- Detener ----------
# SIGINT y no SIGKILL: wf-recorder lo captura, cierra el fichero y lo deja
# finalizado. Con SIGKILL el mp4 queda corrupto.
detener() {
    if ! grabando; then
        aviso "No hay ninguna grabación en curso"
        return 1
    fi
    local fichero="${1:-}"
    [[ -z "$fichero" ]] && fichero="$(cat "$STATE" 2>/dev/null)"
    local t0="$SECONDS"
    pkill -INT -x "$REC"
    # esperar a que salga, hasta 5 s
    while grabando && (( SECONDS - t0 < 5 )); do sleep 0.1; done
    if grabando; then
        aviso "No se ha podido detener la grabación"
        return 1
    fi
    if [[ -n "$fichero" && -f "$fichero" ]]; then
        local tamano duracion
        tamano="$(du -h "$fichero" 2>/dev/null | cut -f1)"
        aviso "Grabación guardada: $(basename "$fichero") (${tamano:-?})"
    else
        aviso "Grabación detenida"
    fi
}

# ---------- Comprobaciones ----------
if ! command -v "$REC" >/dev/null 2>&1; then
    aviso "Falta wf-recorder. Instálalo con: sudo apt install wf-recorder"
    exit 127
fi
[[ -d "$DIR" ]] || mkdir -p "$DIR" 2>/dev/null

# ---------- Si ya está grabando, esto es un "detener" ----------
if grabando; then
    detener
    exit 0
fi

# ---------- Elegir la región ----------
GEO=""
case "${1:-region}" in
    region)
        # -r esquinas redondeadas, -f marco grueso, -p imprime "WxH+X+Y"
        GEO="$(slurp -r 4 -f -p 2>/dev/null)" || exit 0
        [[ -z "$GEO" ]] && exit 0          # Esc: cancelación, sin ruido
        ;;
    full)   ;;
    stop)   detener; exit $? ;;
    *)      echo "uso: $0 [region|full|stop]" >&2; exit 2 ;;
esac

# ---------- Arrancar ----------
FICHERO="$DIR/$(date +'%Y-%m-%d_%H-%M-%S').mp4"
ARGS=(--file-name "$FICHERO" --framerate "$FPS" --codec "$CODEC")
[[ -n "$GEO" ]] && ARGS+=(--geometry "$GEO")
if [[ "$AUDIO" == 1 ]]; then
    ARGS+=(--audio)
else
    ARGS+=(--no-audio)
fi

setsid "$REC" "${ARGS[@]}" >/dev/null 2>&1 &
sleep 1.5

# Si el proceso murió nada más arrancar, casi siempre es el audio (no hay
# servidor de sonido o no hay fuente que capturar): se reintenta sin él.
if ! grabando; then
    if [[ "$AUDIO" == 1 ]]; then
        aviso "Sin audio: no hay servidor de sonido. Grabando solo vídeo."
        ARGS=("${ARGS[@]/--audio/--no-audio}")
        setsid "$REC" "${ARGS[@]}" >/dev/null 2>&1 &
        sleep 1.5
    fi
    grabando || { aviso "No se ha podido iniciar la grabación"; exit 1; }
fi

echo "$FICHERO" > "$STATE"
[[ -n "$GEO" ]] && aviso "Grabando la zona seleccionada" || aviso "Grabando la pantalla completa"
aviso "Corta y finaliza con el mismo atajo"
