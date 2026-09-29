#!/usr/bin/env bash
# ============================================================
# screenrecord.sh — Grabar la pantalla con un atajo (niri / wlroots)
#
# El mismo atajo alterna: si no hay nada grabando, empieza; si ya hay,
# detiene. Así no hace falta acordarse de dos teclas distintas.
#
# Requiere wf-recorder (sudo apt install wf-recorder).
#
# Uso:  ./screenrecord.sh region   -> selecciona la zona con slurp y graba
#       ./screenrecord.sh full     -> graba la pantalla completa
#       ./screenrecord.sh stop     -> detiene la grabación en curso
#
# Ajustes (variables de entorno):
#   SCREENREC_DIR    dónde guardar   (por defecto ~/Vídeos/capturas)
#   SCREENREC_AUDIO  1 = con audio, 0 = solo vídeo   (por defecto 1)
#   SCREENREC_FPS    fotogramas por segundo          (por defecto 30)
#   SCREENREC_CODEC  códec de ffmpeg                 (por defecto libx264)
#
# Dos detalles que costaron sangre y hay que NO tocar:
#   1. --no-damage: sin él, wf-recorder solo pide fotogramas cuando la
#      pantalla "cambia", y con niri nunca le llega el primero: se queda
#      en "selected region 0,0 0x0" y no crea ningún fichero.
#   2. El códec se llama libx264, no h264. Con "h264" responde
#      "Failed to find the given codec" y no graba nada.
#   3. El fichero se pasa con -f. NO existe "--file-name": con esa opción
#      wf-recorder se cae a "recording.mkv" y se queda atascado preguntando
#      "Overwrite? Y/n". De ahí el -y (--overwrite), que además nunca espera.
# ============================================================
set -uo pipefail

DIR="${SCREENREC_DIR:-$HOME/Vídeos/capturas}"
AUDIO="${SCREENREC_AUDIO:-1}"
FPS="${SCREENREC_FPS:-30}"
CODEC="${SCREENREC_CODEC:-libx264}"
REC="wf-recorder"
STATE="${XDG_RUNTIME_DIR:-/tmp}/screenrecord-ultimo"
LOG="${XDG_RUNTIME_DIR:-/tmp}/screenrecord.log"

# Mako es el demonio de notificaciones, pero notify-send no viene instalado en
# este equipo, así que se avisa con zenity, que habla el mismo protocolo.
aviso() {
    zenity --notification --text "$1" >/dev/null 2>&1 &
    disown 2>/dev/null || true
}

grabando() { pgrep -x "$REC" >/dev/null 2>&1; }

# ---------- Detener ----------
# SIGINT y no SIGKILL: wf-recorder lo captura, cierra el fichero y lo deja
# finalizado. Con SIGKILL el mp4 sale corrupto.
detener() {
    if ! grabando; then
        aviso "No hay ninguna grabación en curso"
        return 1
    fi
    local fichero="${1:-}"
    [[ -z "$fichero" ]] && fichero="$(cat "$STATE" 2>/dev/null)"
    local t0="$SECONDS"
    pkill -INT -x "$REC"
    while grabando && (( SECONDS - t0 < 5 )); do sleep 0.1; done
    if grabando; then
        aviso "No se ha podido detener la grabación"
        return 1
    fi
    if [[ -n "$fichero" && -s "$fichero" ]]; then
        local tamano
        tamano="$(du -h "$fichero" 2>/dev/null | cut -f1)"
        aviso "Grabación guardada: $(basename "$fichero") (${tamano:-?})"
    elif [[ -n "$fichero" ]]; then
        aviso "Guardada, pero el fichero ha quedado vacío: $LOG"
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
# slurp imprime "ANCHOxALTO+X+Y"; wf-recorder quiere "X,Y ANCHOxALTO".
GEO=""
case "${1:-region}" in
    region)
        command -v slurp >/dev/null 2>&1 || { aviso "Falta slurp (sudo apt install slurp)"; exit 127; }
        # Aviso ANTES de abrir la selección. Sin esto, pulsar el atajo parece
        # no hacer nada: ya pasó (varias pulsaciones y ni un solo fichero).
        aviso "Selecciona la zona: clic y arrastra con el ratón · Esc cancela"
        sel="$(timeout "${SCREENREC_SEL_TIMEOUT:-60}" slurp -w 2 -d 2>/dev/null)"
        rc=$?
        if (( rc == 124 )); then
            aviso "Selección cancelada: se agotaron los ${SCREENREC_SEL_TIMEOUT:-60} s"
            exit 1
        fi
        (( rc != 0 )) && exit 0                          # Esc: se cancela en silencio
        [[ -z "$sel" ]] && exit 0
        if [[ "$sel" =~ ^([0-9]+)x([0-9]+)\+([0-9]+)\+([0-9]+)$ ]]; then
            GEO="${BASH_REMATCH[3]},${BASH_REMATCH[4]} ${BASH_REMATCH[1]}x${BASH_REMATCH[2]}"
        fi
        if [[ -z "$GEO" ]]; then
            aviso "Selección no válida: $sel"
            exit 1
        fi
        ;;
    full)   ;;
    stop)   detener; exit $? ;;
    *)      echo "uso: $0 [region|full|stop]" >&2; exit 2 ;;
esac

# ---------- Arrancar ----------
: > "$LOG"
FICHERO="$DIR/$(date +'%Y-%m-%d_%H-%M-%S').mp4"
ARGS=(--no-damage --overwrite -f "$FICHERO" --framerate "$FPS" --codec "$CODEC")
[[ -n "$GEO" ]] && ARGS+=(--geometry "$GEO")
if [[ "$AUDIO" == 1 ]]; then ARGS+=(--audio); else ARGS+=(--no-audio); fi

setsid "$REC" "${ARGS[@]}" >"$LOG" 2>&1 &
sleep 2

# Si el proceso murió nada más arrancar se lee el log, porque si no el fallo
# se pierde en silencio (ya pasó: por culpa del códec y del --no-damage).
if ! grabando; then
    if grep -qiE "audio|pulse" "$LOG" 2>/dev/null && [[ "$AUDIO" == 1 ]]; then
        aviso "Sin audio: no se puede capturar. Grabando solo vídeo."
        ARGS=("${ARGS[@]/--audio/--no-audio}")
        setsid "$REC" "${ARGS[@]}" >>"$LOG" 2>&1 &
        sleep 2
    fi
    grabando || {
        aviso "No se ha podido grabar: $(grep -viE '^$' "$LOG" | tail -1)"
        exit 1
    }
fi

echo "$FICHERO" > "$STATE"
if [[ -n "$GEO" ]]; then
    aviso "Grabando la zona ${GEO##* } — el mismo atajo la detiene"
else
    aviso "Grabando la pantalla completa — el mismo atajo la detiene"
fi
